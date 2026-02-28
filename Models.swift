//
//  Models.swift
//  WorkTracker
//

import Foundation
import CoreData

// MARK: - Category Entity
@objc(Category)
public class Category: NSManagedObject {
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var icon: String?
    @NSManaged public var createdAt: Date?
    @NSManaged public var operations: NSSet?
    
    public var wrappedName: String {
        name ?? "Без названия"
    }
    
    public var wrappedIcon: String {
        icon ?? "📁"
    }
    
    public var operationsArray: [Operation] {
        let set = operations as? Set<Operation> ?? []
        return set.sorted { $0.date ?? Date() > $1.date ?? Date() }
    }
}

// MARK: - Operation Entity
@objc(Operation)
public class Operation: NSManagedObject {
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var quantity: Int32
    @NSManaged public var rate: Int32
    @NSManaged public var total: Int32
    @NSManaged public var date: Date?
    @NSManaged public var category: Category?
    
    public var wrappedName: String {
        name ?? "Операция"
    }
    
    public var wrappedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date ?? Date())
    }
}