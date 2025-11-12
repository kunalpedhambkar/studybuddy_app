// This view allows users to select or skip choosing an avatar during onboarding.

import SwiftUI

struct AvatarSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm: AvatarSelectionViewModel // Manages avatar data and Firestore updates

    @State private var selectedIndex: Int? = nil // Tracks which avatar is currently selected

    init(userId: String, displayName: String) {
        _vm = StateObject(wrappedValue: AvatarSelectionViewModel(userId: userId, displayName: displayName))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("Choose an avatar")
                        .font(.title3).bold()
                    Text("Pick one now or skip and we’ll use your initials.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                // Grid of options (scrollable so we can show many variants)
                // Displays multiple avatar options fetched from the ViewModel
                ScrollView(.vertical, showsIndicators: true) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(Array(vm.options.enumerated()), id: \.offset) { i, _ in
                            let opt = vm.options[i]
                            Button {
                                selectedIndex = i
                            } label: {
                                VStack(spacing: 8) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(Color(.systemGray6))
                                            .frame(height: 140)
                                        if let url = opt.url {
                                            // AsyncImage handles loading, success, and error states for avatar images
                                            AsyncImage(url: url) { phase in
                                                switch phase {
                                                case .empty:
                                                    ProgressView() // Loading state
                                                case .success(let image):
                                                    image
                                                        .resizable()
                                                        .scaledToFit()
                                                        .frame(height: 110)
                                                        .clipShape(RoundedRectangle(cornerRadius: 12)) // Success state
                                                case .failure:
                                                    Image(systemName: "person.crop.circle")
                                                        .font(.system(size: 42))
                                                        .foregroundStyle(.secondary) // Error state
                                                @unknown default:
                                                    EmptyView()
                                                }
                                            }
                                        }
                                    }
                                    Text("\(opt.style.rawValue.capitalized)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(selectedIndex == i ? Color.accentColor : Color.clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .frame(maxHeight: 460)

                // Actions
                // Buttons to save the selected avatar or skip selection
                VStack(spacing: 10) {
                    Button {
                        Task {
                            if let i = selectedIndex {
                                let opt = vm.options[i]
                                await vm.saveSelection(style: opt.style, seed: opt.seed, url: opt.url)
                            } else {
                                // If nothing selected, treat as skip (or disable button if you prefer)
                                await vm.skip()
                            }
                            dismiss()
                        }
                    } label: {
                        Text(selectedIndex == nil ? "Continue" : "Use This Avatar")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 14))
                    .controlSize(.large)
                    .frame(height: 52)
                    .disabled(vm.isSaving)
                    .padding(.horizontal, 16)

                    Button("Skip for now") {
                        Task {
                            await vm.skip()
                            dismiss()
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
                    .disabled(vm.isSaving)
                }
                .padding(.bottom, 16)

                if let err = vm.errorMessage {
                    Text(err).font(.footnote).foregroundStyle(.red)
                }
            }
            .navigationTitle("Avatar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Toolbar button allows the user to close the sheet
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
