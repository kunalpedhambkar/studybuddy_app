//
//  StudyBuddyWidgetExtensionBundle.swift
//  StudyBuddyWidgetExtension
//
//  Created by Kunal Rajesh Pedhambkar on 17/10/2025.
//

import WidgetKit
import SwiftUI

@main
struct StudyBuddyWidgetExtensionBundle: WidgetBundle {
    var body: some Widget {
        StudyBuddyWidgetExtension()
        StudyBuddyWidgetExtensionControl()
        StudyBuddyWidgetExtensionLiveActivity()
    }
}
