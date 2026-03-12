//
//  ContentView.swift
//  guldin
//
//  Created by 임상엽 on 5/3/24.
//

import SwiftUI
import UIKit

private struct CustomKeySlotSettings: Codable {
    var tap: String
    var up: String
    var down: String
    var left: String

    static let upperDefault = CustomKeySlotSettings(
        tap: "😘",
        up: "🥰",
        down: "💤",
        left: "😍"
    )

    static let lowerDefault = CustomKeySlotSettings(
        tap: "🤓",
        up: "💨",
        down: "🥺",
        left: "🥹"
    )
}

private struct CustomKeySettings: Codable {
    var upper: CustomKeySlotSettings
    var lower: CustomKeySlotSettings
    var usesHangulConsonantVowelSpacer: Bool

    static let `default` = CustomKeySettings(
        upper: .upperDefault,
        lower: .lowerDefault,
        usesHangulConsonantVowelSpacer: true
    )

    private enum CodingKeys: String, CodingKey {
        case upper
        case lower
        case usesHangulConsonantVowelSpacer
    }

    init(
        upper: CustomKeySlotSettings,
        lower: CustomKeySlotSettings,
        usesHangulConsonantVowelSpacer: Bool
    ) {
        self.upper = upper
        self.lower = lower
        self.usesHangulConsonantVowelSpacer = usesHangulConsonantVowelSpacer
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        upper = try container.decode(CustomKeySlotSettings.self, forKey: .upper)
        lower = try container.decode(CustomKeySlotSettings.self, forKey: .lower)
        usesHangulConsonantVowelSpacer = try container.decodeIfPresent(
            Bool.self,
            forKey: .usesHangulConsonantVowelSpacer
        ) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(upper, forKey: .upper)
        try container.encode(lower, forKey: .lower)
        try container.encode(
            usesHangulConsonantVowelSpacer,
            forKey: .usesHangulConsonantVowelSpacer
        )
    }
}

private enum CustomKeySettingsStore {
    private static let appGroupIdentifier = "group.practice101.guldin1.shared"
    private static let sharedFileName = "custom-key-settings.json"
    private static let pasteboardName = UIPasteboard.Name("practice101.guldin1.customEmojiKey")
    private static let pasteboardType = "practice101.guldin1.customEmojiKey.settings"

    static func load() -> CustomKeySettings {
        if let settings = loadFromSharedContainer() {
            return settings
        }

        if let settings = loadFromLegacyPasteboard() {
            saveToSharedContainer(settings)
            return settings
        }

        return .default
    }

    static func save(_ settings: CustomKeySettings) {
        saveToSharedContainer(settings)
        saveToLegacyPasteboard(settings)
    }

    private static func loadFromSharedContainer() -> CustomKeySettings? {
        guard let url = sharedSettingsURL(),
              let data = try? Data(contentsOf: url) else {
            return nil
        }

        return try? JSONDecoder().decode(CustomKeySettings.self, from: data)
    }

    private static func saveToSharedContainer(_ settings: CustomKeySettings) {
        guard let url = sharedSettingsURL(),
              let data = try? JSONEncoder().encode(settings) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    private static func sharedSettingsURL() -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent(sharedFileName)
    }

    private static func loadFromLegacyPasteboard() -> CustomKeySettings? {
        guard let pasteboard = UIPasteboard(name: pasteboardName, create: false),
              let data = pasteboard.data(forPasteboardType: pasteboardType) else {
            return nil
        }

        if let settings = try? JSONDecoder().decode(CustomKeySettings.self, from: data) {
            return settings
        }

        if let legacyUpperKey = try? JSONDecoder().decode(CustomKeySlotSettings.self, from: data) {
            return CustomKeySettings(
                upper: legacyUpperKey,
                lower: .lowerDefault,
                usesHangulConsonantVowelSpacer: true
            )
        }

        return nil
    }

    private static func saveToLegacyPasteboard(_ settings: CustomKeySettings) {
        guard let pasteboard = UIPasteboard(name: pasteboardName, create: true),
              let data = try? JSONEncoder().encode(settings) else {
            return
        }

        pasteboard.setData(data, forPasteboardType: pasteboardType)
    }
}

struct ContentView: View {
    @State private var usesHangulConsonantVowelSpacer =
        CustomKeySettingsStore.load().usesHangulConsonantVowelSpacer

    private let setupSteps = [
        "앱을 설치한 뒤 iPhone에서 설정을 엽니다.",
        "일반 > 키보드 > 키보드 > 새로운 키보드 추가로 이동합니다.",
        "목록에서 Guldin을 선택합니다.",
        "필요하면 Guldin에서 전체 접근 허용을 켭니다."
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.92, blue: 0.84),
                        Color(red: 0.88, green: 0.92, blue: 0.97)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            Image(systemName: "keyboard.badge.ellipsis")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(Color.black.opacity(0.82))

                            Text("Guldin Keyboard")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.black)

                            Text("이 앱은 키보드를 설치한 뒤 설정에서 직접 활성화해야 사용할 수 있습니다.")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.black.opacity(0.72))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color.white.opacity(0.82))
                        )

                        VStack(alignment: .leading, spacing: 14) {
                            Text("설치 순서")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.black)

                            ForEach(Array(setupSteps.enumerated()), id: \.offset) { index, step in
                                HStack(alignment: .top, spacing: 12) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(width: 28, height: 28)
                                        .background(
                                            Circle()
                                                .fill(Color.black.opacity(0.82))
                                        )

                                    Text(step)
                                        .font(.system(size: 16, weight: .medium, design: .rounded))
                                        .foregroundStyle(Color.black.opacity(0.78))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color.white.opacity(0.92))
                        )

                        NavigationLink {
                            CustomKeySettingsView()
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("커스텀 키 설정")
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)

                                Text("리턴 오른쪽 위에 있는 두 개의 커스텀 키에 대해 기본 입력, 위, 아래, 왼쪽 드래그 입력을 원하는 값으로 바꿀 수 있습니다.")
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.black.opacity(0.72))
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack {
                                    Text("설정 화면 열기")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                .foregroundStyle(.black)
                            }
                            .padding(24)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .fill(Color(red: 0.93, green: 0.96, blue: 0.91))
                            )
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("한글 자판 여백")
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundStyle(.black)

                                    Text("자음 열과 모음 열 사이 공백을 설정합니다.")
                                        .font(.system(size: 15, weight: .medium, design: .rounded))
                                        .foregroundStyle(Color.black.opacity(0.72))
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer()

                                Toggle("", isOn: hangulSpacerBinding)
                                    .labelsHidden()
                                    .toggleStyle(SwitchToggleStyle(tint: Color.black.opacity(0.78)))
                            }

                            Text(usesHangulConsonantVowelSpacer ? "현재 켜짐" : "현재 꺼짐")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.black.opacity(0.58))
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color(red: 0.95, green: 0.94, blue: 0.88))
                        )

                        VStack(alignment: .leading, spacing: 16) {
                            Text("⌘ / ⌥ 사용법")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.black)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("⌘ cmd")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)

                                Text("탭하면 한글 자판으로 돌아오고, 위로 밀면 숫자 자판, 오른쪽으로 밀면 영문 자판으로 바뀝니다.")
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.black.opacity(0.76))
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Divider()

                            VStack(alignment: .leading, spacing: 8) {
                                Text("⌥ option")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)

                                Text("먼저 누른 뒤 숫자를 입력하고 다음 글자를 누르면 그 글자를 입력한 숫자만큼 반복합니다. 예: ⌥ → 3 → 가")
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.black.opacity(0.76))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color(red: 0.97, green: 0.95, blue: 0.90))
                        )

                        VStack(alignment: .leading, spacing: 10) {
                            Text("전체 접근 허용")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            Text("현재 키보드는 보조 입력 기능과 사전 기반 처리 때문에 전체 접근 허용이 필요할 수 있습니다. 먼저 기본 입력이 되는지 확인하고, 필요할 때만 켜면 됩니다.")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.82))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color(red: 0.18, green: 0.20, blue: 0.24))
                        )
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var hangulSpacerBinding: Binding<Bool> {
        Binding(
            get: { usesHangulConsonantVowelSpacer },
            set: { newValue in
                usesHangulConsonantVowelSpacer = newValue
                saveHangulSpacerSetting(newValue)
            }
        )
    }

    private func saveHangulSpacerSetting(_ newValue: Bool) {
        var settings = CustomKeySettingsStore.load()
        settings.usesHangulConsonantVowelSpacer = newValue
        CustomKeySettingsStore.save(settings)
    }
}

private struct CustomKeySettingsView: View {
    @State private var settings = CustomKeySettingsStore.load()
    @State private var didSave = false

    var body: some View {
        Form {
            Section {
                Text("리턴 위에 있는 오른쪽 커스텀 키 2개를 설정합니다. 이모지뿐 아니라 자주 쓰는 문구처럼 여러 글자도 그대로 입력할 수 있습니다.")
            }

            Section("윗 커스텀 키") {
                TextField("그냥 누르기", text: $settings.upper.tap)
                TextField("위로 드래그", text: $settings.upper.up)
                TextField("아래로 드래그", text: $settings.upper.down)
                TextField("왼쪽으로 드래그", text: $settings.upper.left)
            }

            Section("윗 키 미리보기") {
                HStack {
                    previewItem(title: "위", value: settings.upper.up)
                    previewItem(title: "기본", value: settings.upper.tap)
                }

                HStack {
                    previewItem(title: "왼쪽", value: settings.upper.left)
                    previewItem(title: "아래", value: settings.upper.down)
                }
            }

            Section("아랫 커스텀 키") {
                TextField("그냥 누르기", text: $settings.lower.tap)
                TextField("위로 드래그", text: $settings.lower.up)
                TextField("아래로 드래그", text: $settings.lower.down)
                TextField("왼쪽으로 드래그", text: $settings.lower.left)
            }

            Section("아랫 키 미리보기") {
                HStack {
                    previewItem(title: "위", value: settings.lower.up)
                    previewItem(title: "기본", value: settings.lower.tap)
                }

                HStack {
                    previewItem(title: "왼쪽", value: settings.lower.left)
                    previewItem(title: "아래", value: settings.lower.down)
                }
            }

            Section {
                Button("저장") {
                    save()
                }

                Button("기본값으로 되돌리기") {
                    settings.upper = .upperDefault
                    settings.lower = .lowerDefault
                    save()
                }
            }

            if didSave {
                Section {
                    Text("저장되었습니다. 키보드를 다시 열면 바로 반영됩니다.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("커스텀 키 설정")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func previewItem(title: String, value: String) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value.isEmpty ? "없음" : value)
                .font(.title2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
        }
    }

    private func save() {
        CustomKeySettingsStore.save(settings)
        didSave = true
    }
}

#Preview {
    ContentView()
}
