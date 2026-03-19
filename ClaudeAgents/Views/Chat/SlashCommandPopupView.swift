import SwiftUI

struct SlashCommandPopupView: View {
    let commands: [SlashCommand]
    let selectedIndex: Int
    let onSelect: (SlashCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Group by category
            let grouped = Dictionary(grouping: commands, by: \.category)
            let sortedCategories = SlashCommand.Category.allCases.filter { grouped[$0] != nil }

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        var globalIndex = 0
                        ForEach(sortedCategories, id: \.self) { category in
                            if let items = grouped[category] {
                                // Category header
                                Text(category.rawValue)
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.tertiary)
                                    .textCase(.uppercase)
                                    .padding(.horizontal, 12)
                                    .padding(.top, globalIndex == 0 ? 6 : 10)
                                    .padding(.bottom, 4)

                                ForEach(Array(items.enumerated()), id: \.element.id) { _, cmd in
                                    let thisIndex = indexInFlatList(for: cmd)
                                    let isSelected = thisIndex == selectedIndex

                                    Button {
                                        onSelect(cmd)
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: cmd.icon)
                                                .font(.caption)
                                                .foregroundStyle(isSelected ? .primary : .secondary)
                                                .frame(width: 18)

                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(cmd.name)
                                                    .font(.callout)
                                                    .fontWeight(.medium)
                                                    .foregroundStyle(.primary)
                                                Text(cmd.description)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                            }

                                            Spacer()
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 5)
                                        .background(isSelected ? Color.primary.opacity(0.08) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .id(cmd.id)

                                    let _ = { globalIndex += 1 }()
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 4)
                }
                .onChange(of: selectedIndex) {
                    if selectedIndex >= 0 && selectedIndex < commands.count {
                        withAnimation(.easeOut(duration: 0.1)) {
                            proxy.scrollTo(commands[selectedIndex].id, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(width: 320)
        .frame(maxHeight: 300)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.2), radius: 8, y: -2)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(nsColor: .separatorColor), lineWidth: 0.5)
        )
    }

    private func indexInFlatList(for cmd: SlashCommand) -> Int {
        commands.firstIndex(of: cmd) ?? -1
    }
}
