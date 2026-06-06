//
//  livemeethelpApp.swift
//  livemeethelp
//
//  Created by Bodepudi, Anil on 6/5/26.
//

import SwiftUI
import CoreData

@main
struct livemeethelpApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
