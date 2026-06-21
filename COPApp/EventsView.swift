import SwiftUI

struct EventsView: View {
    @Binding var isAdmin: Bool

    @State private var viewMode: ViewMode = .month
    @State private var selectedDate: Date = Date()
    @State private var displayMonth: Date = Date()
    @State private var events: [Event] = []
    @State private var isLoading = false
    @State private var showAddSheet = false
    @State private var errorMessage: String?

    enum ViewMode: String, CaseIterable, Identifiable {
        case day = "Day"
        case week = "Week"
        case month = "Month"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    Picker("View", selection: $viewMode) {
                        ForEach(ViewMode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    Divider()

                    switch viewMode {
                    case .day:
                        DayCalendarView(
                            selectedDate: $selectedDate,
                            events: events,
                            isAdmin: isAdmin,
                            onChanged: { Task { await load() } }
                        )
                    case .week:
                        WeekCalendarView(
                            selectedDate: $selectedDate,
                            events: events,
                            isAdmin: isAdmin,
                            onChanged: { Task { await load() } }
                        )
                    case .month:
                        MonthCalendarView(
                            selectedDate: $selectedDate,
                            displayMonth: $displayMonth,
                            events: events,
                            isAdmin: isAdmin,
                            onChanged: { Task { await load() } }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))

                if isAdmin {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 60)
                            .background(Color.brand)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
                    }
                    .padding(20)
                    .accessibilityLabel("Add event")
                }
            }
            .navigationTitle("Events")
            .sheet(isPresented: $showAddSheet) {
                AddEventView(initialDate: selectedDate) {
                    Task { await load() }
                }
            }
            .task {
                if events.isEmpty { await load() }
            }
            .onAppear { Task { await load() } }
            .refreshable { await load() }
        }
    }

    private func load() async {
        isLoading = true
        do {
            events = try await SupabaseService.fetchEvents()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Day View
struct DayCalendarView: View {
    @Binding var selectedDate: Date
    let events: [Event]
    let isAdmin: Bool
    var onChanged: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            DateNavigator(date: $selectedDate, step: .day) {
                Text(label)
                    .font(.system(size: 18, weight: .bold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            EventListForDay(date: selectedDate, events: events, isAdmin: isAdmin, onChanged: onChanged)
        }
    }

    private var label: String {
        let f = DateFormatter()
        f.dateStyle = .full
        return f.string(from: selectedDate)
    }
}

// MARK: - Week View
struct WeekCalendarView: View {
    @Binding var selectedDate: Date
    let events: [Event]
    let isAdmin: Bool
    var onChanged: () -> Void

    private var weekStart: Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: selectedDate)?.start ?? selectedDate
    }

    private var weekDays: [Date] {
        (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: weekStart) }
    }

    var body: some View {
        VStack(spacing: 0) {
            DateNavigator(date: $selectedDate, step: .weekOfYear) {
                Text(label)
                    .font(.system(size: 17, weight: .bold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            HStack(spacing: 4) {
                ForEach(weekDays, id: \.self) { day in
                    DayCell(
                        date: day,
                        isSelected: Calendar.current.isDate(day, inSameDayAs: selectedDate),
                        hasEvents: hasEvents(on: day),
                        isToday: Calendar.current.isDateInToday(day),
                        showWeekday: true
                    )
                    .onTapGesture { selectedDate = day }
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            Divider()

            EventListForDay(date: selectedDate, events: events, isAdmin: isAdmin, onChanged: onChanged)
        }
    }

    private var label: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        let end = Calendar.current.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
        return "\(f.string(from: weekStart)) – \(f.string(from: end))"
    }

    private func hasEvents(on date: Date) -> Bool {
        events.contains { Calendar.current.isDate($0.startsAt, inSameDayAs: date) }
    }
}

// MARK: - Month View
struct MonthCalendarView: View {
    @Binding var selectedDate: Date
    @Binding var displayMonth: Date
    let events: [Event]
    let isAdmin: Bool
    var onChanged: () -> Void

    private var monthDays: [Date?] {
        let cal = Calendar.current
        guard let monthInterval = cal.dateInterval(of: .month, for: displayMonth) else { return [] }
        let firstWeekday = cal.component(.weekday, from: monthInterval.start)
        let leadingEmpty = firstWeekday - 1
        let daysInMonth = cal.range(of: .day, in: .month, for: displayMonth)?.count ?? 30

        var result: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for i in 0..<daysInMonth {
            if let date = cal.date(byAdding: .day, value: i, to: monthInterval.start) {
                result.append(date)
            }
        }
        let trailing = (7 - result.count % 7) % 7
        result.append(contentsOf: Array(repeating: nil, count: trailing))
        return result
    }

    var body: some View {
        VStack(spacing: 0) {
            DateNavigator(date: $displayMonth, step: .month) {
                Text(label)
                    .font(.system(size: 18, weight: .bold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            HStack(spacing: 4) {
                ForEach(["S", "M", "T", "W", "T", "F", "S"], id: \.self) { day in
                    Text(day)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7),
                spacing: 4
            ) {
                ForEach(monthDays.indices, id: \.self) { idx in
                    if let day = monthDays[idx] {
                        DayCell(
                            date: day,
                            isSelected: Calendar.current.isDate(day, inSameDayAs: selectedDate),
                            hasEvents: hasEvents(on: day),
                            isToday: Calendar.current.isDateInToday(day),
                            showWeekday: false
                        )
                        .onTapGesture { selectedDate = day }
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            Divider()

            EventListForDay(date: selectedDate, events: events, isAdmin: isAdmin, onChanged: onChanged)
        }
    }

    private var label: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: displayMonth)
    }

    private func hasEvents(on date: Date) -> Bool {
        events.contains { Calendar.current.isDate($0.startsAt, inSameDayAs: date) }
    }
}

// MARK: - Day Cell
struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let hasEvents: Bool
    let isToday: Bool
    let showWeekday: Bool

    var body: some View {
        VStack(spacing: 4) {
            if showWeekday {
                Text(weekdayLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
            }

            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 16, weight: isToday ? .bold : .regular))
                .foregroundColor(textColor)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(backgroundFill)
                )
                .overlay(
                    Circle()
                        .stroke(isSelected && !isToday ? Color.brand : Color.clear, lineWidth: 2)
                )

            Circle()
                .fill(hasEvents ? Color.brand : Color.clear)
                .frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var weekdayLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    private var textColor: Color {
        if isToday { return .white }
        if isSelected { return .brand }
        return .primary
    }

    private var backgroundFill: Color {
        if isToday { return .brand }
        return .clear
    }
}

// MARK: - Date Navigator
struct DateNavigator<Label: View>: View {
    @Binding var date: Date
    let step: Calendar.Component
    @ViewBuilder let label: () -> Label

    var body: some View {
        HStack {
            Button {
                offset(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.brand)
                    .frame(width: 32, height: 32)
            }
            Spacer()
            label()
            Spacer()
            Button {
                offset(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.brand)
                    .frame(width: 32, height: 32)
            }
        }
    }

    private func offset(_ direction: Int) {
        if let new = Calendar.current.date(byAdding: step, value: direction, to: date) {
            withAnimation { date = new }
        }
    }
}

// MARK: - Event List
struct EventListForDay: View {
    let date: Date
    let events: [Event]
    let isAdmin: Bool
    var onChanged: () -> Void

    private var eventsForDay: [Event] {
        events
            .filter { Calendar.current.isDate($0.startsAt, inSameDayAs: date) }
            .sorted { $0.startsAt < $1.startsAt }
    }

    var body: some View {
        ScrollView {
            if eventsForDay.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.minus")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No events on this day")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 50)
                .frame(maxWidth: .infinity)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(eventsForDay) { event in
                        NavigationLink {
                            EventDetailView(
                                event: event,
                                isAdmin: isAdmin,
                                onChanged: onChanged
                            )
                        } label: {
                            EventCard(event: event)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
        }
    }
}

// MARK: - Event Card
struct EventCard: View {
    let event: Event

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(Color.brand)
                .frame(width: 4)
                .cornerRadius(2)

            VStack(alignment: .leading, spacing: 6) {
                Text(event.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)

                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text(timeRange)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                if let loc = event.location, !loc.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.circle")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                        Text(loc)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }

                if let desc = event.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 13))
                        .foregroundColor(.primary.opacity(0.75))
                        .lineLimit(3)
                }

                if !event.reminders.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.brand)
                        Text("\(event.reminders.count) reminder\(event.reminders.count == 1 ? "" : "s")")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.brand)
                    }
                    .padding(.top, 2)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }

    private var timeRange: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return "\(f.string(from: event.startsAt)) – \(f.string(from: event.endsAt))"
    }
}

#Preview {
    EventsView(isAdmin: .constant(true))
}
