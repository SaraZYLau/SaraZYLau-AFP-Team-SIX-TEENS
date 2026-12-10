//
//  LogoView.swift
//  TeamSIXTEEN
//
//  Created by Sahaya Merin Victor Babu on 6/12/2026.
//


import SwiftUI

struct Logo: View {
    var size: CGFloat = 150

    var body: some View {
        ZStack {
            // Orbital rings
            OrbitRing(
                size: size,
                tilt: 65,
                duration: 12,
                reverse: false
            )

            OrbitRing(
                size: size,
                tilt: -55,
                duration: 15,
                reverse: true
            )

            OrbitRing(
                size: size,
                tilt: 35,
                duration: 18,
                reverse: false
            )

            OrbitRing(
                size: size,
                tilt: -70,
                duration: 20,
                reverse: true
            )

            // Central animated audio bars
            AudioBars(size: size * 0.48)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Animated orbital rings


struct OrbitRing: View {
    let size: CGFloat
    let tilt: Double
    let duration: Double
    let reverse: Bool

    @State private var rotation = false

    var body: some View {
        ZStack {
            // Complete orbital ring, visible immediately
            Ellipse()
                .stroke(
                    LinearGradient(
                        colors: [
                            .purple,
                            .pink,
                            .orange,
                            .purple
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(
                        lineWidth: size * 0.035,
                        lineCap: .round
                    )
                )
                .frame(
                    width: size * 1.35,
                    height: size * 0.65
                )

            // Orbiting particle
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.purple, .pink],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.09)
                .offset(x: size * 0.45)
        }
        // Keep the ring flat and fully formed
        .rotationEffect(
            .degrees(tilt + (rotation ? 360 : 0))
        )
        .animation(
            .linear(duration: duration)
                .repeatForever(autoreverses: false),
            value: rotation
        )
        .onAppear {
            rotation = true
        }
    }
}

// MARK: - Animated audio bars

struct AudioBars: View {
    let size: CGFloat

    @State private var animate = false

    private let heights: [CGFloat] = [
        0.35, 0.60, 0.85, 1.0,
        0.75, 0.95, 0.65, 0.40
    ]

    var body: some View {
        HStack(spacing: size * 0.025) {
            ForEach(heights.indices, id: \.self) { index in
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                .orange,
                                .pink,
                                .purple
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(
                        width: size * 0.075,
                        height: size * heights[index]
                    )
                    .scaleEffect(
                        y: animate
                            ? 0.45 + CGFloat(index % 3) * 0.25
                            : 1.0,
                        anchor: .center
                    )
                    .animation(
                        .easeInOut(duration: 0.45)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.09),
                        value: animate
                    )
            }
        }
        .onAppear {
            animate = true
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        Logo(size: 200)
    }
}
