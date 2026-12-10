import SwiftUI

/// Planner home: Today / Week / Month / Year views following the Web period rules.
/// Regular width (iPad) uses a two-column layout; compact width falls back to one column.
struct PlannerHomeView: View {
    @Bindable var viewModel: PlannerViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var editorTarget: EditorTarget?
    @State private var pendingDelete: TaskItem?

    private enum EditorTarget: Identifiable {
        case new
        case edit(TaskItem)

        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let plan): return plan.id.uuidString
            }
        }
    }

    private var isRegular: Bool { horizontalSizeClass == .regular }

    var body: some View {
        Group {
            if isRegular {
                NavigationSplitView {
                    plannerColumn
                        .navigationSplitViewColumnWidth(min: 340, ideal: 420, max: 520)
                } detail: {
                    NavigationStack { detailColumn }
                }
            } else {
                NavigationStack { plannerColumn }
            }
        }
        .sheet(item: $editorTarget) { target in
            editor(for: target)
        }
        .confirmationDialog(
            "Delete this plan?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { plan in
            Button("Delete", role: .destructive) { viewModel.delete(plan) }
                .accessibilityIdentifier("confirmDeleteButton")
            Button("Cancel", role: .cancel) {}
        } message: { plan in
            Text("\"\(plan.title)\" and its completion history will be removed. This cannot be undone.")
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear { viewModel.reload() }
        .task { await viewModel.refreshReminderAuthorization() }
    }

    // MARK: - Columns

    private var plannerColumn: some View {
        VStack(spacing: 12) {
            header
                .padding(.horizontal)
            planList
        }
        .padding(.top, 8)
        .navigationTitle("Planner")
        .searchable(text: $viewModel.listOptions.query, prompt: "Search title, notes, link")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                listOptionsMenu
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Today") { viewModel.goToToday() }
                    .disabled(viewModel.isShowingCurrentPeriod)
                    .accessibilityIdentifier("returnToTodayButton")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editorTarget = .new
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add plan")
                .accessibilityIdentifier("addPlanButton")
            }
        }
    }

    @ViewBuilder
    private var detailColumn: some View {
        if let plan = viewModel.selectedPlan {
            PlanDetailView(
                plan: plan,
                isCompleted: viewModel.isCompleted(plan),
                periodTitle: viewModel.periodTitle,
                onToggle: { viewModel.toggle(plan) },
                onEdit: { editorTarget = .edit(plan) },
                onArchive: { viewModel.archive(plan) },
                onDelete: { pendingDelete = plan }
            )
        } else {
            ContentUnavailableView(
                "Select a plan",
                systemImage: "sidebar.right",
                description: Text("Choose a plan to see its details.")
            )
            .accessibilityIdentifier("emptyDetailState")
        }
    }

    // MARK: - Filter / sort

    private var listOptionsMenu: some View {
        Menu {
            Picker("Sort", selection: $viewModel.listOptions.sort) {
                ForEach(PlanSortMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            Picker("Category", selection: $viewModel.listOptions.category) {
                Text("All categories").tag(PlanListOptions.allCategories)
                ForEach(viewModel.categories, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
        } label: {
            Image(systemName: viewModel.listOptions.category == PlanListOptions.allCategories
                  ? "line.3.horizontal.decrease.circle"
                  : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityLabel("Sort and filter")
        .accessibilityIdentifier("listOptionsMenu")
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 12) {
            Picker("Planner view", selection: $viewModel.mode) {
                ForEach(PlannerMode.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("plannerViewPicker")

            periodNavigation

            if viewModel.mode == .week {
                weekDayPicker
            }
        }
    }

    private var periodNavigation: some View {
        let ids = navigationIdentifiers
        return HStack {
            Button {
                viewModel.goToPrevious()
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Previous")
            .accessibilityIdentifier(ids.previous)

            Spacer()

            VStack(spacing: 2) {
                Text(viewModel.periodTitle)
                    .font(.headline)
                    .accessibilityIdentifier(ids.title)
                let total = viewModel.periodPlanCount
                if total > 0 {
                    Text("\(viewModel.completedCount) of \(total) done")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("periodProgress")
                }
            }

            Spacer()

            Button {
                viewModel.goToNext()
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Next")
            .accessibilityIdentifier(ids.next)
        }
    }

    private var navigationIdentifiers: (previous: String, next: String, title: String) {
        switch viewModel.mode {
        case .today: return ("previousDateButton", "nextDateButton", "selectedDateTitle")
        case .week: return ("previousWeekButton", "nextWeekButton", "selectedWeekTitle")
        case .month, .year: return ("previousPeriodButton", "nextPeriodButton", "selectedPeriodTitle")
        }
    }

    private var weekDayPicker: some View {
        let calendar = viewModel.calendar.calendar
        return HStack(spacing: 6) {
            ForEach(Array(viewModel.weekDates.enumerated()), id: \.offset) { index, day in
                let isSelected = calendar.isDate(day, inSameDayAs: viewModel.selectedDate)
                Button {
                    viewModel.select(day: day)
                } label: {
                    VStack(spacing: 2) {
                        Text(day.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.caption2)
                        Text(day.formatted(.dateTime.day()))
                            .font(.callout.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        isSelected ? Color.accentColor.opacity(0.18) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("weekDay-\(index)")
            }
        }
    }

    // MARK: - List

    private var planList: some View {
        let scheduled = viewModel.visiblePlans
        let unscheduled = viewModel.unscheduledPlans
        return List(selection: isRegular ? $viewModel.selectedPlanID : nil) {
            if !scheduled.isEmpty {
                Section(viewModel.mode.basePeriod.displayName) {
                    ForEach(scheduled) { plan in
                        row(for: plan)
                    }
                }
            }
            if !unscheduled.isEmpty {
                Section {
                    ForEach(unscheduled) { plan in
                        row(for: plan)
                    }
                } header: {
                    Text("Unscheduled")
                } footer: {
                    Text("Created before periods were available. Edit a plan to give it a period.")
                }
                .accessibilityIdentifier("unscheduledPlansList")
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if scheduled.isEmpty && unscheduled.isEmpty && viewModel.listOptions.isFiltering {
                ContentUnavailableView.search(text: viewModel.listOptions.query)
                    .accessibilityIdentifier("noFilterResultsState")
            } else if scheduled.isEmpty && unscheduled.isEmpty {
                ContentUnavailableView {
                    Label("No \(viewModel.mode.basePeriod.displayName.lowercased()) plans", systemImage: "calendar")
                } description: {
                    Text("Tap + to add a plan for this period.")
                } actions: {
                    Button("Add Plan") { editorTarget = .new }
                }
                .accessibilityIdentifier("emptyPlannerState")
            }
        }
    }

    private func row(for plan: TaskItem) -> some View {
        PlanRowView(
            plan: plan,
            isCompleted: viewModel.isCompleted(plan),
            onToggle: { viewModel.toggle(plan) }
        )
        .tag(plan.id)
        .onTapGesture {
            if isRegular {
                viewModel.selectedPlanID = plan.id
            } else {
                editorTarget = .edit(plan)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = plan }
            Button("Archive", systemImage: "archivebox") { viewModel.archive(plan) }
                .tint(.orange)
        }
        .swipeActions(edge: .leading) {
            Button("Edit", systemImage: "pencil") { editorTarget = .edit(plan) }
                .tint(.blue)
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil") { editorTarget = .edit(plan) }
            Button("Archive", systemImage: "archivebox") { viewModel.archive(plan) }
            Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = plan }
        }
    }

    // MARK: - Editor

    @ViewBuilder
    private func editor(for target: EditorTarget) -> some View {
        switch target {
        case .new:
            PlanEditorSheet(
                draft: viewModel.newDraft(),
                isEditing: false,
                isSaving: viewModel.isSaving,
                availableCategories: viewModel.categories,
                reminderAuthorization: viewModel.reminderAuthorization,
                onRequestReminderAuthorization: { await viewModel.requestReminderAuthorization() }
            ) { draft in
                viewModel.save(draft, editing: nil)
            }
        case .edit(let plan):
            PlanEditorSheet(
                draft: PlanDraft(plan: plan),
                isEditing: true,
                isSaving: viewModel.isSaving,
                availableCategories: viewModel.categories,
                reminderAuthorization: viewModel.reminderAuthorization,
                onRequestReminderAuthorization: { await viewModel.requestReminderAuthorization() }
            ) { draft in
                viewModel.save(draft, editing: plan)
            }
        }
    }
}
