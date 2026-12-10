
import SwiftUI
import UIKit

struct WelcomeView: View {

    // MARK: - Animation States

    @State private var showMainPage = false
    @State private var showBrand = false
    @State private var showTagline = false

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    // MARK: - Design Properties

    private let designSize = CGSize(width: 559.113, height: 862)

    private let background = Color(
        red: 18.0 / 255,
        green: 10.0 / 255,
        blue: 79.0 / 255
    )

    private let wordmark = Color(
        red: 0.84452,
        green: 0.36834,
        blue: 0.17795
    )

    // MARK: - Main View

    var body: some View {

        GeometryReader { screen in

            let scale = min(
                screen.size.width / designSize.width,
                screen.size.height / designSize.height
            )

            ZStack(alignment: .topLeading) {

                // Animated frequency waveform
                RadialPulse()

                    .accessibilityHidden(true)

                // Netflix-style HedzUp title animation
                NetflixTitle(
                    text: "HedzUp",
                    font: brandFont(64),
                    isAnimating: showBrand
                )
                .tracking(-2.688)
                .fixedSize()
                .offset(x: 171, y: 400)

                // Tagline fade-in animation
                Text("Hear what’s happening!")
                    .font(brandFont(15))
                    .tracking(-0.63)
                    .fixedSize()
                    .opacity(showTagline ? 1 : 0)
                    .offset(x: 211, y: 478)
                    .animation(
                        .easeIn(duration: 0.7)
                            .delay(0.9),
                        value: showTagline
                    )
            }
            .foregroundStyle(wordmark)
            .frame(
                width: designSize.width,
                height: designSize.height
            )
            .scaleEffect(scale)
            .position(
                x: screen.size.width / 2,
                y: screen.size.height / 2
            )
        }

        .background(background)
        .ignoresSafeArea()
        .statusBarHidden(true)

        // MARK: - Welcome Animations and Timer

        .onAppear {

            // Start the title animation
            showBrand = true

            // Start the tagline fade-in
            showTagline = true

            // Automatically navigate to landing page
            DispatchQueue.main.asyncAfter(
                deadline: .now() + (reduceMotion ? 2 : 4)
            ) {

                withAnimation(.easeInOut(duration: 0.4)) {
                    showMainPage = true
                }
            }
        }

        // MARK: - Landing Page Navigation

        .fullScreenCover(isPresented: $showMainPage) {
            ContentView()
        }
    }

    // MARK: - Brand Font

    private func brandFont(_ size: CGFloat) -> Font {

        if UIFont(name: "Inter-SemiBold", size: size) != nil {
            return .custom("Inter-SemiBold", fixedSize: size)
        }

        return .system(size: size, weight: .semibold)
    }
}


// MARK: - Netflix Style Letter Animation

private struct NetflixTitle: View {

    let text: String
    let font: Font
    let isAnimating: Bool

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var revealed: [Bool]

    init(
        text: String,
        font: Font,
        isAnimating: Bool
    ) {
        self.text = text
        self.font = font
        self.isAnimating = isAnimating

        _revealed = State(
            initialValue: Array(
                repeating: false,
                count: text.count
            )
        )
    }

    var body: some View {

        HStack(spacing: 0) {

            ForEach(
                Array(text.enumerated()),
                id: \.offset
            ) { index, char in

                let letter = String(char)

                Text(letter)
                    .font(font)
                    .foregroundStyle(.white)

                    // Orange reveal overlay
                    .overlay(

                        Text(letter)
                            .font(font)
                            .foregroundStyle(
                                Color(
                                    red: 0.95,
                                    green: 0.52,
                                    blue: 0.22
                                )
                            )
                            .opacity(
                                revealed[index] ? 1 : 0
                            )
                            .blur(
                                radius: revealed[index] ? 0 : 6
                            )
                    )

                    // Letter scale animation
                    .scaleEffect(
                        revealed[index] ? 1.0 : 0.8
                    )

                    // Letter fade-in
                    .opacity(
                        revealed[index] ? 1 : 0
                    )

                    // Orange glow
                    .shadow(
                        color: Color(
                            red: 0.95,
                            green: 0.52,
                            blue: 0.22
                        ).opacity(
                            revealed[index] ? 0.7 : 0
                        ),
                        radius: revealed[index] ? 10 : 0
                    )

                    // Netflix-style spring animation
                    .animation(
                        .spring(
                            response: 0.5,
                            dampingFraction: 0.8
                        )
                        .delay(0.08 * Double(index)),
                        value: revealed[index]
                    )
            }
        }

        .onChange(of: isAnimating) { _, newValue in

            if newValue {
                revealLetters()
            }
        }

        .onAppear {

            if isAnimating {
                revealLetters()
            }
        }
    }

    // MARK: - Reveal Letters

    private func revealLetters() {

        // Respect Reduce Motion accessibility setting
        if reduceMotion {

            revealed = Array(
                repeating: true,
                count: text.count
            )

            return
        }

        for i in revealed.indices {

            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.08 * Double(i)
            ) {

                withAnimation {

                    revealed[i] = true
                }
            }
        }
    }
}


// MARK: - Radial Pulse Animation

private struct RadialPulse: View {

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var start = Date()

    var body: some View {

        TimelineView(
            .animation(
                minimumInterval: 1.0 / 60,
                paused: reduceMotion
            )
        ) { tick in

            Canvas { context, _ in

                let elapsed = max(
                    0,
                    tick.date.timeIntervalSince(start)
                )

                let sample = reduceMotion
                    ? 0
                    : elapsed.truncatingRemainder(dividingBy: 3) * 6

                let lower = min(17, Int(sample))

                let mix = CGFloat(
                    sample - Double(lower)
                )

                var waveform = Path()

                for bar in Self.bars {

                    let trim = bar.trim[lower]
                        + (bar.trim[lower + 1] - bar.trim[lower]) * mix

                    waveform.move(to: bar.anchor)

                    waveform.addLine(
                        to: CGPoint(
                            x: bar.anchor.x + bar.dx * trim,
                            y: bar.anchor.y + bar.dy * trim
                        )
                    )
                }

                context.stroke(
                    waveform,
                    with: .linearGradient(
                        Self.gradient,
                        startPoint: Self.gradientPoint(at: 0),
                        endPoint: Self.gradientPoint(at: 1)
                    ),
                    style: StrokeStyle(
                        lineWidth: 2.6,
                        lineCap: .round
                    )
                )
            }
        }

        .onAppear {
            start = Date()
        }
    }


    // MARK: - Bar Structure

    private struct Bar {

        let anchor: CGPoint
        let dx: CGFloat
        let dy: CGFloat
        let trim: [CGFloat]
    }


    // MARK: - Waveform Bars

    private static let bars: [Bar] = {

        let alphabet = Array(
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_".utf8
        )

        let tracks = trimSamples.split(
            whereSeparator: \.isWhitespace
        )

        return zip(lengths, tracks).enumerated().map { index, pair in

            let (length, track) = pair

            let angle = 2 * Double.pi * Double(index) / 144

            let x = sin(angle) * 1.05455
            let y = -cos(angle)

            let magnitude = hypot(x, y)

            let ux = CGFloat(x / magnitude)
            let uy = CGFloat(y / magnitude)

            let trim: [CGFloat] = track.utf8.compactMap { byte in

                alphabet.firstIndex(of: byte).map {
                    0.4 + CGFloat($0) / 105
                }
            }

            return Bar(
                anchor: CGPoint(
                    x: 285.467 + 171.019 * ux,
                    y: 441.446 + 171.019 * uy
                ),
                dx: length * ux,
                dy: length * uy,
                trim: [1] + trim + [1]
            )
        }
    }()


    // MARK: - Gradient Position

    private static func gradientPoint(at t: CGFloat) -> CGPoint {

        let x: CGFloat = 0.00159615
        let y: CGFloat = 0.00034694

        let distance = (t + 0.020) / (x * x + y * y)

        return CGPoint(
            x: 20 + x * distance,
            y: 196 + y * distance
        )
    }


    // MARK: - Gradient Colours

    private static let gradient = Gradient(stops: [

        .init(
            color: Color(
                red: 0.816,
                green: 0.357,
                blue: 0.173
            ),
            location: 0.16346
        ),

        .init(
            color: Color(
                red: 1.000,
                green: 0.553,
                blue: 0.157
            ),
            location: 0.30000
        ),

        .init(
            color: Color(
                red: 1.000,
                green: 0.553,
                blue: 0.157
            ),
            location: 0.32212
        ),

        .init(
            color: Color(
                red: 0.459,
                green: 0.286,
                blue: 0.910
            ),
            location: 0.57000
        ),

        .init(
            color: Color(
                red: 0.869,
                green: 0.413,
                blue: 0.168
            ),
            location: 0.62500
        ),

        .init(
            color: Color(
                red: 0.655,
                green: 0.169,
                blue: 0.796
            ),
            location: 0.80000
        ),

        .init(
            color: Color(
                red: 0.794,
                green: 0.191,
                blue: 0.587
            ),
            location: 0.96154
        ),

        .init(
            color: Color(
                red: 0.827,
                green: 0.196,
                blue: 0.537
            ),
            location: 1.00000
        )
    ])


    // MARK: - Waveform Lengths

    private static let lengths: [CGFloat] = [

        53,57,55,52,49,67,51,44,89,97,87,104,
        104,104,75,50,65,49,35,45,49,51,50,50,
        62,56,42,53,52,42,46,52,70,69,61,81,
        77,55,55,52,50,45,41,69,80,69,99,113,
        98,84,65,72,58,38,49,52,41,41,40,41,
        38,29,36,38,28,35,47,52,58,57,74,74,
        45,50,51,34,33,33,41,43,35,43,49,39,
        40,44,45,45,39,64,92,74,98,124,107,93,
        70,70,65,40,43,52,42,41,40,40,39,34,
        37,43,35,38,52,60,73,74,95,114,78,73,
        83,58,47,45,51,57,43,45,51,40,36,38,
        36,35,27,32,46,37,37,46,41,38,34,35
    ]


    // MARK: - Waveform Samples

    // One track per bar: 17 interior samples,
    // with full length at both ends.

    private static let trimSamples = """

    dCKalnjfedZUVgu21 dENaijiiieXQUiy30 dIQZegilleUNTk03z fLRXadinneRLUm13y

    gNSVYcjpodPKTm12x iPSUVajrpePJTl12y jRSSTZjrrfPJRkz1y lTSRRXissgQIQix1z

    nVTPOUgsuiSIOfv00 qZUOLRftvkTJOdsyz tdWMIOetxlUKOcpuy wjYKELdtxlVNQblpx

    0oZIBKdsvkXRUbgiv 3saHBLcqrjaXYaacu 6uaIDMblmiedcYUWt 7ubKGOZghhijfWPTs

    7ucNKPWbdhmngUMQs 6ueRNQUWahoqiTKPs 6ugUQRSTXgqsjUKOr 5vhWSSRRVfqtkUJNq

    5vjYUSRQTequlVJMp 4wkaVTRPSdqvmWJLo 4vlcXUQNRdqvmVJLo 3uleaVPLQdrvlUJMo

    1smhdWNJPftvjSINp zqnlgWLHQhvuhQJQq xpqqiUIGSkvsdPMTq upuujSFGUmvpbQPVq

    sqyxjQEHWntmaSSXo rs1zjPEIYmqkaVWXm qs30kQFJYknicZYXk ps42mRGKXilhdbaXj

    nq43oUIKVgjheecXi ln35rXKKUdhgfgfZi jk15ubNMTaeegiibh hh05veROSXacglldi

    gfx4whVSTVVYgopfi fev1vjbXVSQUfqshh gdrwsmhdWOLRgtuhh hdnqqpoiXLGPhuugi

    jbhkotunXIEPiusfj lZbfnwzpWGEQispek mXWbnz2qWGFRhpmem nUTZn14rWHGSgmkeo

    nTQXm14sXIHSfkjep nSPVl15tZJISejifq nSOUl15uaLJSdjhfq nRNTk16vbLJSdihfr

    nQMSj16vbMKTdhgfr nPKSk16ubOMUcfffs nMIRl25tbQPVbdegu mJGSn23rbTTWZZciw

    kGFUo10pdXWWVWcly jFGWoywogcZVRTdp0 iFIXmusolibSMRes1 iGKXjppppmcQJQft1

    iJMWfknruqePIOft1 kMOVbgkrxtgPGNes0 mPPUYcirzxjRGLbq0 nSRUWYeq00mTHKZoz

    pVUUUUbo02qWIJWly qZXVSQXl04tZKJUiw rdbXQNTj06vcMKTfu rhgZPJQi06wdPNUcr

    slkaMGOhz5vfTRVZo tqoaKEOiy2tgZXWVk vtpZIEPivxrjebWRh wvoXIGRhrtqnkeVNg

    ywnVIITgnppqogUKf ywmVKKTeknqtrhSIf zvlVLLTchlqutiSIf zvlVLMTbgkqvujSIf

    zvlWMMTaejqwvjTIf zvmWMMSZdipwvkTIf zvmXNMSYchpxwlUIf zvlXOOSWZfpyylTIf

    ytkYRQSTWdq0zlSIg yqiZVTSPRcr20kRJh wmhdaXQLNbt4ziRLj tihhgZOGKbv5yhTPl

    qeimlaLDJbv3whWUn mbjqpcKBIbt0uiaZn kYjtsdLBIZqwskfdo hVjuufMCHXmtrmkhp

    gShuviPEHUipponlq fPetxlTGHSelnoqps eNbrxnWJIRbhlossu eLZqwpZMKQYdhnuvw

    eKYovpaPNRVZemwyx eKYntncTRSTUamy1y eMZmqldXVTPPXm03y fPakmiecZTMKVn23y

    hTbhihhhcSHHVp32w jWbeegllePEGWr3zv mZaachooeNCGXr1wu naZYbjrqdLBGYrzuu

    paYWaksrdKAHZqxsu pbXWaktsdKAGYpwsu qbXValuteLAGXovru qbXVZlvufMAFWnuru

    rcXUZlvvgMBFVlsqu sdWSYlwwhNBFUjqov udUPWmyxhODHUhmmv wdRNWnzxhPGJUdhkw

    ycOLWozvgRKNTXbhy zbNLYoxsgVQQQRVg0 0bNNZntpgaXTOLQf1 0bPQaknligdVLGNf2

    0dTTagiikliXJCKd1 0fWWadefkpmaKBHa0 0iaYabadkrqdLAFXy 0kdbbZXajstgNBEUw

    zlgecYVYhtvjQCDRu zmigeYTVgtxmSDCPs xmkjfYRTftynUEDPr vmnnhWPSfvzoUGEPp

    tmqqhUNRhwznUHHQo soushSLSjxylUKLRm rqxtePKVmyviVOORj rt0sbNLYowshXSRQh

    sv0rZMNbpuphaWSNe sx0pXMPcosohdZTLd sx0oWNRdoqnjfbTKc sxznWNRdnpnkhdUJb

    rwzoXORcmonljfVJa qvzoYPScknmllgWJa puzpaQSbjmmmnjXJZ otypbSTagjknqmZJY

    orwocVWadfiotpbJY notneaabZafqxtcJX nkolhgeaVUds1vdJY mfijlmjZQQdt2vdLb

    kYbhpsmYNOcu2udPe iRWhswnXLNct0tfUh gMSguzpXLOcrwrhZl fIOev0qYMObotpjeo

    fFLcu0raOPalqokiq fEJZs0tcQQZjnnlks gDHXq0ueSQYhmmlmu gDFVpzufTRYgkkmov

    gCEUoytgVTYfijmqx gBEUnxsfWVZdfhmsz fAFWnupfYYabcgov0 eAHYnrmebbaYYfrz1

    """
}


// MARK: - Preview

#Preview {
    WelcomeView()
        .environment(NewsStore())
}

