//
//  StudyBuddyWidgetExtensionLiveActivity.swift
//  StudyBuddyWidgetExtension
//
//  Created by Kunal Rajesh Pedhambkar on 17/10/2025.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct StudyBuddyWidgetExtensionAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct StudyBuddyWidgetExtensionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyBuddyWidgetExtensionAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension StudyBuddyWidgetExtensionAttributes {
    fileprivate static var preview: StudyBuddyWidgetExtensionAttributes {
        StudyBuddyWidgetExtensionAttributes(name: "World")
    }
}

extension StudyBuddyWidgetExtensionAttributes.ContentState {
    fileprivate static var smiley: StudyBuddyWidgetExtensionAttributes.ContentState {
        StudyBuddyWidgetExtensionAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: StudyBuddyWidgetExtensionAttributes.ContentState {
         StudyBuddyWidgetExtensionAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: StudyBuddyWidgetExtensionAttributes.preview) {
   StudyBuddyWidgetExtensionLiveActivity()
} contentStates: {
    StudyBuddyWidgetExtensionAttributes.ContentState.smiley
    StudyBuddyWidgetExtensionAttributes.ContentState.starEyes
}
