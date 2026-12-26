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
                                    let pulled
