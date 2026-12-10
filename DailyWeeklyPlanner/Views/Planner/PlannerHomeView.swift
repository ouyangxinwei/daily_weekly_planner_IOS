import SwiftUI
import SwiftData

/// Planner home shell with real local tasks shown as unscheduled items.
/// Date assignment and Web period semantics are intentionally not inferred here.
struct PlannerHomeView: View {
    private enum PlannerMode: String, CaseIterable, Identifiable {
        case today = "Today"
        case week = "Week"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]

    @State private var mode: PlannerMode = .today
    @State private var selectedDate = Calendar.current.startOfDay(for: .now)
    @State private var isPresentingNewPlan = false
    @State private var saveError: String?

    private var plannerCalendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }

    private var weekDates: [Date] {
        guard let interval = plannerCalendar.dateInterval(of: .weekOfYear, for: selectedDate) else { return [] }
        return (0..<7).compactMap { plannerCalendar.date(byAdding: .day, value: $0, to: interval.start) }
    }

    private var weekTitle: String {
        guard let first = weekDates.first, let last = weekDates.last else {
            return selectedDate.formatted(date: .long, time: .omitted)
        }
        return first.formatted(.dateTime.month(.abbreviated).day()) + " – " + last.formatted(.dateTime.month(.abbreviated).day().year())
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Picker("Planner view", selection: $mode) {
                    ForEach(PlannerMode.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("plannerViewPicker")

                if mode == .today {
                    dayNavigation
                    todayContent
                } else {
                    weekNavigation
                    weekDayPicker
                    weekPlaceholder
                }

                Spacer(minLength: 0)
            }
            .padding()
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationTitle("Planner")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresentingNewPlan = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add plan")
                    .accessibilityIdentifier("addPlanButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Today") {
                        selectedDate = plannerCalendar.startOfDay(for: .now)
                    }
                    .disabled(plannerCalendar.isDateInToday(selectedDate))
                    .accessibilityIdentifier("returnToTodayButton")
                }
            }
            .sheet(isPresented: $isPresentingNewPlan) {
                NewPlanSheet { title, notes in
                    addPlan(title: title, notes: notes)
                }
            }
            .alert("Unable to save plan", isPresented: saveErrorBinding) {
                Button("OK", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "Please try again.")
            }
        }
    }

    private var todayContent: some View {
        Group {
            if tasks.isEmpty {
                ContentUnavailableView {
                    Label("No plans yet", systemImage: "calendar")
                } description: {
                    Text("Create a plan to start building your local planner.")
                } actions: {
                    Button("Add plan") {
                        isPresentingNewPlan = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .accessibilityIdentifier("emptyPlannerState")
            } else {
                List {
                    Section {
                        ForEach(tasks) { task in
                            taskRow(task)
                        }
                    } header: {
                        Text("Unscheduled")
                    } footer: {
                        Text("These plans have no assigned date. They are not counted as plans for the selected day.")
                    }
                }
                .listStyle(.insetGrouped)
                .accessibilityIdentifier("unscheduledPlansList")
            }
        }
    }

    private var dayNavigation: some View {
        HStack {
            Button {
                moveDate(by: -1)
            } label: {
                Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous day")
            .accessibilityIdentifier("previousDateButton")

            Spacer()

            VStack(spacing: 4) {
                Text(selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                    .font(.title3.weight(.semibold))
                    .accessibilityIdentifier("selectedDateTitle")
                if plannerCalendar.isDateInToday(selectedDate) {
                    Text("Today").font(.caption).foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                moveDate(by: 1)
            } label: {
                Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Next day")
            .accessibilityIdentifier("nextDateButton")
        }
    }

    private var weekNavigation: some View {
        HStack {
            Button {
                moveDate(by: -7)
            } label: {
                Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous week")
            .accessibilityIdentifier("previousWeekButton")

            Spacer()

            Text(weekTitle)
                .font(.title3.weight(.semibold))
                .accessibilityIdentifier("selectedWeekTitle")

            Spacer()

            Button {
                moveDate(by: 7)
            } label: {
                Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Next week")
            .accessibilityIdentifier("nextWeekButton")
        }
    }

    private var weekDayPicker: some View {
        HStack(spacing: 6) {
            ForEach(weekDates, id: \.self) { date in
                let selected = plannerCalendar.isDate(date, inSameDayAs: selectedDate)
                Button {
                    selectedDate = plannerCalendar.startOfDay(for: date)
                } label: {
                    VStack(spacing: 8) {
                        Text(date.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption)
                            .foregroundStyle(selected ? Color.white : Color.secondary)
                        Text(date.formatted(.dateTime.day()))
                            .font(.headline)
                            .foregroundStyle(selected ? Color.white : Color.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(selected ? Color.accentColor : Color(uiColor: .secondarySystemBackground))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("weekDay-\(plannerCalendar.component(.weekday, from: date))")
            }
        }
    }

    private var weekPlaceholder: some View {
        ContentUnavailableView(
            "Week view is next",
            systemImage: "calendar",
            description: Text("The weekly layout is ready. Date-based plan assignment and weekly content will be connected after the local date rules are confirmed.")
        )
        .accessibilityIdentifier("weekPlanContentPlaceholder")
    }

    private func taskRow(_ task: TaskItem) -> some View {
        Button {
            toggleCompletion(task)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isCompleted ? Color.accentColor : Color.secondary)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(task.isCompleted ? Color.secondary : Color.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !task.notes.isEmpty {
                        Text(task.notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(task.isCompleted ? "Mark \(task.title) incomplete" : "Mark \(task.title) complete")
        .accessibilityIdentifier("plan-\(task.id.uuidString)")
    }

    private var saveErrorBinding: Binding<Bool> {
        Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )
    }

    private func addPlan(title: String, notes: String) {
        do {
            try TaskViewModel(modelContext: modelContext).addTask(title: title, notes: notes)
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func toggleCompletion(_ task: TaskItem) {
        do {
            try TaskViewModel(modelContext: modelContext).toggleCompletion(for: task)
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func moveDate(by days: Int) {
        guard let newDate = plannerCalendar.date(byAdding: .day, value: days, to: selectedDate) else { return }
        selectedDate = plannerCalendar.startOfDay(for: newDate)
    }
}

private struct NewPlanSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""

    let onSave: (String, String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Plan") {
                    TextField("Title", text: $title)
                        .accessibilityIdentifier("newPlanTitleField")
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityIdentifier("newPlanNotesField")
                }

                Section {
                    Text("This plan is saved locally without an assigned date or time.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(title, notes)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("saveNewPlanButton")
                }
            }
        }
    }
}
