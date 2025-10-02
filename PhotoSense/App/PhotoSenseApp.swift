//
//  PhotoSenseApp.swift
//  PhotoSense
//
//  Created by Kai Gangi on 9/13/25.
//

import SwiftUI

@main
struct PhotoSenseApp: App {
    var body: some Scene {
        WindowGroup {
            ChatScreen(viewModel: ChatViewModel())
        }
    }
}
