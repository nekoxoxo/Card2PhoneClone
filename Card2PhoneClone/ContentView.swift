import SwiftUI
import PhotosUI
import UIKit

struct ContentView: View {
    // Persistent Card2Phone settings
    @AppStorage("cardSize") private var cardSize: Double = 165.0
    @AppStorage("doubleTapToSpawn") private var doubleTapToSpawn: Bool = true
    @AppStorage("allowRandomTilt") private var allowRandomTilt: Bool = false
    @AppStorage("edgeClipMargin") private var edgeClipMargin: Double = 36.0
    @AppStorage("shadowStrength") private var shadowStrength: Double = 0.45

    // Background tuning (saved between launches)
    @AppStorage("wallpaperScale") private var wallpaperScale: Double = 1.0
    @AppStorage("wallpaperOffsetX") private var wallpaperOffsetX: Double = 0.0
    @AppStorage("wallpaperOffsetY") private var wallpaperOffsetY: Double = 0.0
    @AppStorage("wallpaperBrightness") private var wallpaperBrightness: Double = 0.0
    @AppStorage("useCustomBackground") private var useCustomBackground: Bool = false

    // Live state
    @State private var isCardVisible = false
    @State private var cardPosition: CGPoint = .zero
    @State private var cardRotation: Double = 0.0
    @State private var showControls = false
    @State private var customBackgroundImage: UIImage? = nil

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                // 1. Edge-to-edge background layer
                backgroundLayer
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()

                // 2. Tap / double-tap spawn catcher
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(count: doubleTapToSpawn ? 2 : 1) {
                        guard !isCardVisible else { return }
                        cardPosition = CGPoint(
                            x: proxy.size.width * 0.5,
                            y: proxy.size.height * 0.54
                        )
                        cardRotation = allowRandomTilt ? Double.random(in: -6...6) : 0.0
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                            isCardVisible = true
                        }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }

                // 3. Folded card with drag-to-offscreen clipping
                if isCardVisible {
                    foldedCardAsset
                        .frame(width: cardSize, height: cardSize * 1.28)
                        .rotationEffect(.degrees(cardRotation))
                        .shadow(
                            color: .black.opacity(shadowStrength),
                            radius: 14,
                            x: 0,
                            y: 10
                        )
                        .position(cardPosition)
                        .transition(.scale(scale: 0.55).combined(with: .opacity))
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    cardPosition = value.location
                                }
                                .onEnded { value in
                                    let loc = value.location
                                    let pulledOffEdge =
                                        loc.x < edgeClipMargin ||
                                        loc.x > proxy.size.width - edgeClipMargin ||
                                        loc.y < edgeClipMargin ||
                                        loc.y > proxy.size.height - edgeClipMargin

                                    if pulledOffEdge {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        withAnimation(.easeOut(duration: 0.18)) {
                                            isCardVisible = false
                                        }
                                    }
                                }
                        )
                }

                // 4. Secret long-press zone in top-left corner
                VStack {
                    HStack {
                        Color.clear
                            .contentShape(Rectangle())
                            .frame(width: 110, height: 100)
                            .onLongPressGesture(minimumDuration: 0.8) {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                showControls = true
                            }
                        Spacer()
                    }
                    Spacer()
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            customBackgroundImage = BackgroundStore.load()
        }
        .sheet(isPresented: $showControls) {
            CardControlsSheet(
                cardSize: $cardSize,
                doubleTapToSpawn: $doubleTapToSpawn,
                allowRandomTilt: $allowRandomTilt,
                edgeClipMargin: $edgeClipMargin,
                shadowStrength: $shadowStrength,
                wallpaperScale: $wallpaperScale,
                wallpaperOffsetX: $wallpaperOffsetX,
                wallpaperOffsetY: $wallpaperOffsetY,
                wallpaperBrightness: $wallpaperBrightness,
                useCustomBackground: $useCustomBackground,
                customBackgroundImage: $customBackgroundImage,
                onResetCard: {
                    isCardVisible = false
                    cardPosition = .zero
                    cardRotation = 0.0
                    showControls = false
                },
                onResetWallpaper: {
                    wallpaperScale = 1.0
                    wallpaperOffsetX = 0.0
                    wallpaperOffsetY = 0.0
                    wallpaperBrightness = 0.0
                }
            )
            .preferredColorScheme(.dark)
        }
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        Group {
            if useCustomBackground, let custom = customBackgroundImage {
                Image(uiImage: custom)
                    .resizable()
                    .scaledToFill()
            } else if let path = Bundle.main.path(forResource: "lockscreen_bg", ofType: "png"),
                      let uiImage = UIImage(contentsOfFile: path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else if let asset = UIImage(named: "lockscreen_bg") {
                Image(uiImage: asset)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(white: 0.14), Color(white: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .scaleEffect(wallpaperScale)
        .offset(x: wallpaperOffsetX, y: wallpaperOffsetY)
        .brightness(wallpaperBrightness)
    }

    @ViewBuilder
    private var foldedCardAsset: some View {
        if let path = Bundle.main.path(forResource: "folded_card", ofType: "png"),
           let uiImage = UIImage(contentsOfFile: path) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
        } else if let asset = UIImage(named: "folded_card") {
            Image(uiImage: asset)
                .resizable()
                .scaledToFit()
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Color.red.opacity(0.85), lineWidth: 2)
                        .padding(6)
                )
                .overlay(
                    Text("♥")
                        .font(.system(size: cardSize * 0.35))
                        .foregroundColor(.red)
                )
        }
    }
}

// MARK: - Persistent Photo Storage
private enum BackgroundStore {
    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("custom_bg.jpg")
    }

    static func save(_ image: UIImage) {
        if let data = image.jpegData(compressionQuality: 0.92) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    static func load() -> UIImage? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    static func delete() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

// MARK: - Trick Controls Sheet
private struct CardControlsSheet: View {
    @Binding var cardSize: Double
    @Binding var doubleTapToSpawn: Bool
    @Binding var allowRandomTilt: Bool
    @Binding var edgeClipMargin: Double
    @Binding var shadowStrength: Double
    @Binding var wallpaperScale: Double
    @Binding var wallpaperOffsetX: Double
    @Binding var wallpaperOffsetY: Double
    @Binding var wallpaperBrightness: Double
    @Binding var useCustomBackground: Bool
    @Binding var customBackgroundImage: UIImage?
    let onResetCard: () -> Void
    let onResetWallpaper: () -> Void

    @State private var selectedPhotoItem: PhotosPickerItem? = nil

    var body: some View {
        NavigationView {
            Form {
                Section("Card Reveal") {
                    VStack(alignment: .leading) {
                        Text("Card Size: \(Int(cardSize)) pt")
                        Slider(value: $cardSize, in: 90...260, step: 5)
                    }
                    Toggle("Double-Tap to Spawn (Off = Single-Tap)", isOn: $doubleTapToSpawn)
                    Toggle("Allow Slight Random Tilt", isOn: $allowRandomTilt)
                    VStack(alignment: .leading) {
                        Text("Edge Clip Distance: \(Int(edgeClipMargin)) pt")
                        Slider(value: $edgeClipMargin, in: 10...90, step: 2)
                    }
                    VStack(alignment: .leading) {
                        Text("Drop Shadow: \(Int(shadowStrength * 100))%")
                        Slider(value: $shadowStrength, in: 0.0...0.85, step: 0.05)
                    }
                    Button("Hide / Reset Card", action: onResetCard)
                }

                Section("Screen Background") {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label("Choose Background from Photos", systemImage: "photo.on.rectangle")
                    }
                    .task(id: selectedPhotoItem) {
                        guard let selectedPhotoItem else { return }
                        if let data = try? await selectedPhotoItem.loadTransferable(type: Data.self),
                           let uiImage = UIImage(data: data) {
                            BackgroundStore.save(uiImage)
                            customBackgroundImage = uiImage
                            useCustomBackground = true
                        }
                    }

                    if customBackgroundImage != nil {
                        Toggle("Use Custom Photo Background", isOn: $useCustomBackground)

                        Button("Remove Custom Background", role: .destructive) {
                            BackgroundStore.delete()
                            customBackgroundImage = nil
                            useCustomBackground = false
                            selectedPhotoItem = nil
                        }
                    }

                    VStack(alignment: .leading) {
                        Text("Zoom: \(Int(wallpaperScale * 100))%")
                        Slider(value: $wallpaperScale, in: 0.8...1.8, step: 0.02)
                    }
                    VStack(alignment: .leading) {
                        Text("Horizontal Shift (X): \(Int(wallpaperOffsetX)) pt")
                        Slider(value: $wallpaperOffsetX, in: -120...120, step: 1)
                    }
                    VStack(alignment: .leading) {
                        Text("Vertical Shift (Y): \(Int(wallpaperOffsetY)) pt")
                        Slider(value: $wallpaperOffsetY, in: -180...180, step: 1)
                    }
                    VStack(alignment: .leading) {
                        Text("Brightness: \(String(format: "%.2f", wallpaperBrightness))")
                        Slider(value: $wallpaperBrightness, in: -0.4...0.4, step: 0.02)
                    }
                    Button("Reset Wallpaper Position", action: onResetWallpaper)
                }
            }
            .navigationTitle("Card2Phone Controls")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
