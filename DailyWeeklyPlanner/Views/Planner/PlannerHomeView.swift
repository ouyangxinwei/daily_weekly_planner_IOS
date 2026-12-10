import SwiftUI

/// The Planner home shell. Real plan content will be connected in a later step.
struct PlannerHomeView: View {
    private enum PlannerMode: String, CaseIterable, Identifiable {
        case today = "Today"
        case week = "Week"
        var id: String { rawValue }
    }

    @State private var mode: PlannerMode = .today
    @State private var selectedDate = Calendar.current.startOfDay(for: .now)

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
                    ForEach(PlannerMode.allCases) { option in Text(option.rawValue).tag(option) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("plannerViewPicker")

                if mode == .today {
                    dayNavigation
                } else {
                    weekNavigation
                    weekDayPicker
                }

                planPlaceholder
                Spacer(minLength: 0)
            }
            .padding()
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationTitle("Planner")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Today") { selectedDate = plannerCalendar.startOfDay(for: .now) }
                        .disabled(plannerCalendar.isDateInToday(selectedDate))
                        .accessibilityIdentifier("returnToTodayButton")
                }
            }
        }
    }

    private var dayNavigation: some View {
        HStack {
            Button { moveDate(by: -1) } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("Previous day")
                .accessibilityIdentifier("previousDateButton")
            Spacer()
            VStack(spacing: 4) {
                Text(selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                    .font(.title3.weight(.semibold))
                    .accessibilityIdentifier("selectedDateTitle")
                if plannerCalendar.isDateInToday(selectedDate) { Text("Today").font(.caption).foregroundStyle(.secondary) }
            }
            Spacer()
            Button { moveDate(by: 1) } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("Next day")
                .accessibilityIdentifier("nextDateButton")
        }
    }

    private var weekNavigation: some View {
        HStack {
            Button { moveDate(by: -7) } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("Previous week")
                .accessibilityIdentifier("previousWeekButton")
            Spacer()
            Text(weekTitle).font(.title3.weight(.semibold)).accessibilityIdentifier("selectedWeekTitle")
            Spacer()
            Button { moveDate(by: 7) } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("Next week")
                .accessibilityIdentifier("nextWeekButton")
        }
    }

    private var weekDayPicker: some View {
        HStack(spacing: 6) {
            ForEach(weekDates, id: \.self) { date in
                let selected = plannerCalendar.isDate(date, inSameDayAs: selectedDate)
                Button { selectedDate = plannerCalendar.startOfDay(for: date) } label: {
                    VStack(spacing: 8) {
                        Text(date.formatted(.dateTime.weekday(.narrow))).font(.caption).foregroundStyle(selected ? Color.white : Color.secondary)
                        Text(date.formatted(.dateTime.day())).font(.headline).foregroundStyle(selected ? Color.white : Color.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(selected ? Color.accentColor : Color(uiColor: .secondarySystemBackground)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("weekDay-\(plannerCalendar.component(.weekday, from: date))")
            }
        }
    }

    private var planPlaceholder: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar").font(.system(size: 32)).foregroundStyle(.secondary)
            Text("Your plans will appear here").font(.headline)
            Text("Today and Week navigation are ready. Real plan data and creation will be connected in the next step.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 36).padding(.horizontal, 20)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityIdentifier("planContentPlaceholder")
    }

    private func moveDate(by days: Int) {
        guard let newDate = plannerCalendar.date(byAdding: .day, value: days, to: selectedDate) else { return }
        selectedDate = plannerCalendar.startOfDay(for: newDate)
    }
}
