//
//  AppDelegate.swift
//  BackgroundProcess
//
//  Created by Deepu mishra on 11/03/26.
//

import UIKit
import BackgroundTasks

@main
class AppDelegate: UIResponder, UIApplicationDelegate {


  static let backgroundTaskIdentifier = "com.swiftdev.BackgroundProcess.backgroundTask"
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
  
        
        BGTaskScheduler.shared.register(forTaskWithIdentifier: AppDelegate.backgroundTaskIdentifier, using: nil) { task in
            
            guard let refreshTask = task as? BGAppRefreshTask else { return }
            self.handleAppRefresh(task: refreshTask)
        }
        
        return true
    }
    
    
    // MARK: - Handle Background App Refresh
    private func handleAppRefresh(task: BGAppRefreshTask) {
        print("🔄 Background refresh started")

        // Schedule the next background refresh immediately
        scheduleBackgroundRefresh()

        // Create an operation to perform the API call
        let apiService = APIService()

        // Set expiration handler — called when the system is about to terminate the task
        task.expirationHandler = {
            print("⚠️ Background task expired before completion")
            apiService.cancelCurrentRequest()
            task.setTaskCompleted(success: false)
        }

        // Perform the API call
        apiService.fetchData { result in
            switch result {
            case .success(let data):
                print("✅ Background fetch succeeded: \(data.message)")
                // Persist the fetched data (UserDefaults, CoreData, etc.)
                UserDefaults.standard.set(data.message, forKey: "lastFetchedMessage")
                UserDefaults.standard.set(Date(), forKey: "lastFetchDate")
                task.setTaskCompleted(success: true)

            case .failure(let error):
                print("❌ Background fetch failed: \(error.localizedDescription)")
                task.setTaskCompleted(success: false)
            }
        }
    }

    // MARK: - Schedule Next Background Refresh
    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: AppDelegate.backgroundTaskIdentifier)
        // Earliest begin date: 15 minutes from now (system may delay further)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)

        do {
            try BGTaskScheduler.shared.submit(request)
            print("📅 Background refresh scheduled successfully")
        } catch BGTaskScheduler.Error.notPermitted {
            print("❌ Background refresh not permitted — check capabilities & Info.plist")
        } catch BGTaskScheduler.Error.tooManyPendingTaskRequests {
            print("⚠️ Too many pending background task requests")
        } catch {
            print("❌ Failed to schedule background refresh: \(error)")
        }
    }
    
    
    
    

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }


}

