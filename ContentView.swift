//
//  ContentView.swift
//  WorkTracker
//

import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedTab = 0
    @State private var showingAddOperation = false
    
    var body: some View {
        TabView(selection: $selectedTab) {
            AddOperationView()
                .tabItem {
                    Label("Добавить", systemImage: "plus.circle")
                }
                .tag(0)
            
            HistoryView()
                .tabItem {
                    Label("История", systemImage: "calendar")
                }
                .tag(1)
            
            ReportView()
                .tabItem {
                    Label("Отчёт", systemImage: "chart.bar")
                }
                .tag(2)
        }
        .onAppear {
            addDefaultData()
        }
    }
    
    private func addDefaultData() {
        let fetchRequest: NSFetchRequest<Category> = Category.fetchRequest()
        
        do {
            let count = try viewContext.count(for: fetchRequest)
            if count == 0 {
                let categories = [
                    ("Подготовка", "🔧"),
                    ("Замена", "🔄"),
                    ("Сборка", "🔨"),
                    ("Доп. время", "⏱️")
                ]
                
                for (name, icon) in categories {
                    let category = Category(context: viewContext)
                    category.id = UUID()
                    category.name = name
                    category.icon = icon
                    category.createdAt = Date()
                }
                
                try viewContext.save()
            }
        } catch {
            print("Ошибка: \(error)")
        }
    }
}

struct AddOperationView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Category.name, ascending: true)])
    private var categories: FetchedResults<Category>
    
    @State private var selectedCategory: Category?
    @State private var operationName = ""
    @State private var quantity = "1"
    @State private var rate = ""
    @State private var showingAddSheet = false
    
    var body: some View {
        NavigationView {
            List {
                ForEach(categories) { category in
                    Button(action: {
                        selectedCategory = category
                        showingAddSheet = true
                    }) {
                        HStack {
                            Text(category.wrappedIcon)
                                .font(.title2)
                            
                            VStack(alignment: .leading) {
                                Text(category.wrappedName)
                                    .font(.headline)
                                
                                let todayTotal = getTodayTotal(for: category)
                                if todayTotal > 0 {
                                    Text("Сегодня: \(todayTotal) ₽")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Выберите категорию")
        }
        .sheet(isPresented: $showingAddSheet) {
            if let category = selectedCategory {
                AddOperationDetailView(
                    category: category,
                    isPresented: $showingAddSheet
                )
            }
        }
    }
    
    private func getTodayTotal(for category: Category) -> Int32 {
        let today = Calendar.current.startOfDay(for: Date())
        return category.operationsArray
            .filter { Calendar.current.isDate($0.date ?? Date(), inSameDayAs: today) }
            .reduce(0) { $0 + $1.total }
    }
}

struct AddOperationDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let category: Category
    @Binding var isPresented: Bool
    
    @State private var operationName = ""
    @State private var quantity = "1"
    @State private var rate = ""
    @State private var recentOps: [String] = []
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Категория")) {
                    HStack {
                        Text(category.wrappedIcon)
                        Text(category.wrappedName)
                    }
                }
                
                Section(header: Text("Название операции")) {
                    TextField("Например: Плата 243", text: $operationName)
                    
                    if !recentOps.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(recentOps, id: \.self) { name in
                                    Button(name) {
                                        operationName = name
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }
                        }
                    }
                }
                
                Section(header: Text("Параметры")) {
                    HStack {
                        Text("Количество:")
                        TextField("1", text: $quantity)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("Ставка (₽):")
                        TextField("0", text: $rate)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    if let qty = Int32(quantity), let r = Int32(rate) {
                        HStack {
                            Text("Итого:")
                            Spacer()
                            Text("\(qty * r) ₽")
                                .font(.headline)
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                Section {
                    Button("Сохранить") {
                        saveOperation()
                    }
                    .disabled(operationName.isEmpty || rate.isEmpty)
                }
            }
            .navigationTitle("Новая операция")
            .navigationBarItems(trailing: Button("Отмена") {
                isPresented = false
            })
            .onAppear {
                loadRecentOperations()
            }
        }
    }
    
    private func loadRecentOperations() {
        let fetchRequest: NSFetchRequest<Operation> = Operation.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "category == %@", category)
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Operation.date, ascending: false)]
        fetchRequest.fetchLimit = 5
        
        do {
            let ops = try viewContext.fetch(fetchRequest)
            recentOps = Array(Set(ops.map { $0.wrappedName })).prefix(3).map { $0 }
        } catch {
            print("Ошибка загрузки: \(error)")
        }
    }
    
    private func saveOperation() {
        guard let qty = Int32(quantity),
              let r = Int32(rate),
              !operationName.isEmpty else { return }
        
        let operation = Operation(context: viewContext)
        operation.id = UUID()
        operation.name = operationName
        operation.quantity = qty
        operation.rate = r
        operation.total = qty * r
        operation.date = Date()
        operation.category = category
        
        do {
            try viewContext.save()
            isPresented = false
        } catch {
            print("Ошибка сохранения: \(error)")
        }
    }
}

struct HistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Operation.date, ascending: false)])
    private var operations: FetchedResults<Operation>
    
    var body: some View {
        NavigationView {
            List {
                ForEach(groupedByDay.keys.sorted(by: >), id: \.self) { date in
                    Section(header: dayHeader(for: date)) {
                        ForEach(groupedByDay[date] ?? []) { operation in
                            HStack {
                                Text(operation.category?.wrappedIcon ?? "📋")
                                
                                VStack(alignment: .leading) {
                                    Text(operation.wrappedName)
                                        .font(.headline)
                                    Text("\(operation.quantity) шт × \(operation.rate) ₽")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Text("\(operation.total) ₽")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("История")
        }
    }
    
    private var groupedByDay: [Date: [Operation]] {
        Dictionary(grouping: operations) { operation in
            Calendar.current.startOfDay(for: operation.date ?? Date())
        }
    }
    
    private func dayHeader(for date: Date) -> some View {
        let dayOps = groupedByDay[date] ?? []
        let total = dayOps.reduce(0) { $0 + $1.total }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        
        return HStack {
            Text(formatter.string(from: date))
                .font(.headline)
            Spacer()
            Text("\(total) ₽")
                .foregroundColor(.blue)
        }
    }
}

struct ReportView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(sortDescriptors: [])
    private var operations: FetchedResults<Operation>
    
    @State private var selectedMonth = Date()
    
    var body: some View {
        NavigationView {
            VStack {
                // Выбор месяца
                HStack {
                    Button(action: { changeMonth(by: -1) }) {
                        Image(systemName: "chevron.left")
                    }
                    
                    Spacer()
                    
                    Text(monthString)
                        .font(.headline)
                    
                    Spacer()
                    
                    Button(action: { changeMonth(by: 1) }) {
                        Image(systemName: "chevron.right")
                    }
                }
                .padding()
                
                // Статистика
                List {
                    let monthOps = monthOperations
                    
                    Section(header: Text("Общая статистика")) {
                        HStack {
                            StatItem(title: "Операций", value: "\(monthOps.count)")
                            StatItem(title: "Штук", value: "\(monthOps.reduce(0) { $0 + $1.quantity })")
                            StatItem(title: "Сумма", value: "\(monthOps.reduce(0) { $0 + $1.total }) ₽")
                        }
                    }
                    
                    Section(header: Text("По категориям")) {
                        ForEach(categoryStats) { stat in
                            HStack {
                                Text(stat.icon)
                                Text(stat.name)
                                Spacer()
                                Text("\(stat.quantity) шт")
                                Text("\(stat.total) ₽")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Отчёт")
        }
    }
    
    private var monthOperations: [Operation] {
        operations.filter { op in
            guard let date = op.date else { return false }
            return Calendar.current.isDate(date, equalTo: selectedMonth, toGranularity: .month)
        }
    }
    
    private var monthString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: selectedMonth).capitalized
    }
    
    private var categoryStats: [CategoryStat] {
        let monthOps = monthOperations
        var stats: [String: CategoryStat] = [:]
        
        for op in monthOps {
            let catName = op.category?.wrappedName ?? "Другое"
            let icon = op.category?.wrappedIcon ?? "📋"
            
            let stat = stats[catName] ?? CategoryStat(name: catName, icon: icon)
            stat.quantity += Int(op.quantity)
            stat.total += Int(op.total)
            stats[catName] = stat
        }
        
        return stats.values.sorted { $0.total > $1.total }
    }
    
    private func changeMonth(by value: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = newDate
        }
    }
}

struct StatItem: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
    }
}

class CategoryStat: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    var quantity: Int = 0
    var total: Int = 0
    
    init(name: String, icon: String) {
        self.name = name
        self.icon = icon
    }
}