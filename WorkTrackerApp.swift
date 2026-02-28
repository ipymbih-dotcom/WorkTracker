//
//  WorkTrackerApp.swift
//  WorkTracker
//

import SwiftUI

@main
struct WorkTrackerApp: App {
    let persistenceController = PersistenceController.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}