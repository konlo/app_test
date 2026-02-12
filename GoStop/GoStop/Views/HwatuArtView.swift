//
//  HwatuArtView.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import SwiftUI

struct HwatuArtView: View {
    let month: Month
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                switch month {
                case .january: // Pine (Song) - Sun & Pine
                    Drawings.January(size: geometry.size)
                case .february: // Plum (Mae) - Bird & Blossom
                    Drawings.February(size: geometry.size)
                case .march: // Cherry (Sakura) - Curtain & Flower
                    Drawings.March(size: geometry.size)
                case .april: // Wisteria (Heuk) - Vines & Bird
                    Drawings.April(size: geometry.size)
                case .may: // Iris (Nan) - Bridge & Flower
                    Drawings.May(size: geometry.size)
                case .june: // Peony (Mok) - Butterfly & Flower
                    Drawings.June(size: geometry.size)
                case .july: // Clover (Hong) - Boar & Leaves
                    Drawings.July(size: geometry.size)
                case .august: // Moon (Gong) - Moon & Hills
                    Drawings.August(size: geometry.size)
                case .september: // Chrysanthemum (Guk) - Cup & Flower
                    Drawings.September(size: geometry.size)
                case .october: // Maple (Dan) - Deer & Leaf
                    Drawings.October(size: geometry.size)
                case .november: // Paulownia (O) - Phoenix & Leaf
                    Drawings.November(size: geometry.size)
                case .december: // Rain (Bi) - Umbrella & Willow
                    Drawings.December(size: geometry.size)
                }
            }
        }
    }
}

struct Drawings {
    struct January: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Red Sun
                Circle()
                    .fill(Color.red)
                    .frame(width: size.width * 0.6, height: size.width * 0.6)
                    .position(x: size.width * 0.5, y: size.height * 0.3)
                
                // Pine Tree hints (Green triangles)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height))
                    path.addLine(to: CGPoint(x: size.width * 0.3, y: size.height * 0.5))
                    path.addLine(to: CGPoint(x: size.width * 0.6, y: size.height))
                }
                .fill(Color.green.opacity(0.8))
            }
        }
    }
    
    struct February: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Branch
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height * 0.7))
                    path.addQuadCurve(to: CGPoint(x: size.width, y: size.height * 0.3), control: CGPoint(x: size.width * 0.5, y: size.height * 0.8))
                }
                .stroke(Color.black.opacity(0.6), lineWidth: 3)
                
                // Plum Blossoms (Red dots)
                Circle().fill(Color.red).frame(width: 10, height: 10).position(x: size.width * 0.2, y: size.height * 0.6)
                Circle().fill(Color.red).frame(width: 12, height: 12).position(x: size.width * 0.5, y: size.height * 0.5)
                Circle().fill(Color.pink).frame(width: 8, height: 8).position(x: size.width * 0.8, y: size.height * 0.35)
                
                // Bird hint (Green/Yellow)
                Circle().fill(Color.yellow).frame(width: 15, height: 15).position(x: size.width * 0.6, y: size.height * 0.45)
            }
        }
    }
    
    struct March: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Cherry Blossoms (Pink clusters)
                ForEach(0..<5) { i in
                    Circle()
                        .fill(Color.pink.opacity(0.7))
                        .frame(width: 20, height: 20)
                        .position(
                            x: size.width * (0.2 + 0.15 * Double(i)),
                            y: size.height * (0.2 + 0.1 * Double(i % 2))
                        )
                }
                
                // Camp Curtain (Stripes at bottom)
                VStack(spacing: 0) {
                    Spacer()
                    HStack(spacing: 0) {
                        Color.red
                        Color.purple
                        Color.red
                        Color.purple
                        Color.red
                    }
                    .frame(height: size.height * 0.3)
                }
            }
        }
    }
    
    struct April: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Wisteria Vines (Black hanging shapes)
                HStack(spacing: 5) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(Color.black)
                            .frame(width: 10, height: size.height * (0.4 + 0.1 * Double(i % 2)))
                    }
                }
                .position(x: size.width * 0.3, y: size.height * 0.3)
                
                // Bird
                Image(systemName: "bird.fill")
                    .foregroundColor(.red)
                    .font(.system(size: 15))
                    .position(x: size.width * 0.7, y: size.height * 0.2)
            }
        }
    }
    
    struct May: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Iris (Purple)
                Path { path in
                    path.move(to: CGPoint(x: size.width * 0.2, y: size.height))
                    path.addLine(to: CGPoint(x: size.width * 0.2, y: size.height * 0.4))
                }
                .stroke(Color.green, lineWidth: 3)
                
                Circle().fill(Color.purple).frame(width: 15, height: 15).position(x: size.width * 0.2, y: size.height * 0.4)
                
                // Bridge (Brown planks)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height * 0.7))
                    path.addLine(to: CGPoint(x: size.width * 0.6, y: size.height * 0.8))
                }
                .stroke(Color.brown, lineWidth: 8)
            }
        }
    }
    
    struct June: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Peony (Large Red Flower)
                Circle()
                    .fill(Color.red)
                    .frame(width: size.width * 0.5, height: size.width * 0.5)
                    .position(x: size.width * 0.5, y: size.height * 0.5)
                
                // Leaves
                Circle().fill(Color.green).frame(width: 20).position(x: size.width * 0.3, y: size.height * 0.7)
                Circle().fill(Color.green).frame(width: 20).position(x: size.width * 0.7, y: size.height * 0.7)
                
                // Butterfly
                Image(systemName: "ladybug.fill") // approx for butterfly
                    .foregroundColor(.blue)
                    .position(x: size.width * 0.8, y: size.height * 0.3)
            }
        }
    }
    
    struct July: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Bush Clover (Red/Green specks filling)
                ForEach(0..<10) { i in
                    Circle()
                        .fill(i % 2 == 0 ? Color.red : Color.green)
                        .frame(width: 8, height: 8)
                        .position(
                            x: CGFloat.random(in: 0...size.width),
                            y: CGFloat.random(in: 0...size.height)
                        )
                }
                
                // Boar (Small brown shape)
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.brown)
                    .frame(width: 30, height: 20)
                    .position(x: size.width * 0.5, y: size.height * 0.6)
            }
        }
    }
    
    struct August: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Red Sky
                Color.red.frame(height: size.height * 0.4).position(x: size.width/2, y: size.height * 0.2)
                
                // White Moon
                Circle()
                    .fill(Color.white)
                    .frame(width: size.width * 0.5)
                    .position(x: size.width * 0.5, y: size.height * 0.25)
                
                // Black Hills
                Circle()
                    .fill(Color.black)
                    .frame(width: size.width * 1.5, height: size.height)
                    .position(x: size.width * 0.5, y: size.height * 1.1)
            }
        }
    }
    
    struct September: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Chrysanthemum (Yellow)
                Circle()
                    .fill(Color.yellow)
                    .frame(width: 40, height: 40)
                    .position(x: size.width * 0.5, y: size.height * 0.5)
                
                // Cup (Red)
                Path { path in
                    path.move(to: CGPoint(x: size.width * 0.4, y: size.height * 0.7))
                    path.addQuadCurve(to: CGPoint(x: size.width * 0.6, y: size.height * 0.7), control: CGPoint(x: size.width * 0.5, y: size.height * 0.8))
                }
                .fill(Color.red)
            }
        }
    }
    
    struct October: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Maple (Orange/Yellow Stars)
                Image(systemName: "leaf.fill")
                    .foregroundColor(.orange)
                    .position(x: size.width * 0.3, y: size.height * 0.3)
                
                Image(systemName: "leaf.fill")
                    .foregroundColor(.yellow)
                    .position(x: size.width * 0.7, y: size.height * 0.5)
                
                // Deer (Brown)
                 RoundedRectangle(cornerRadius: 3)
                    .fill(Color.brown)
                    .frame(width: 25, height: 35)
                    .position(x: size.width * 0.5, y: size.height * 0.7)
            }
        }
    }
    
    struct November: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Paulownia (Black/Purple Leaves)
                VStack {
                    Circle().fill(Color.black).frame(width: 20)
                    HStack {
                        Circle().fill(Color.black).frame(width: 20)
                        Circle().fill(Color.black).frame(width: 20)
                    }
                }
                .position(x: size.width * 0.5, y: size.height * 0.5)
                
                // Phoenix element (Red)
                 Circle().fill(Color.red).frame(width: 10).position(x: size.width * 0.5, y: size.height * 0.3)
            }
        }
    }
    
    struct December: View {
        let size: CGSize
        var body: some View {
            ZStack {
                // Rain (Blue lines)
                HStack(spacing: 8) {
                    ForEach(0..<4) { _ in
                        Rectangle()
                            .fill(Color.blue.opacity(0.5))
                            .frame(width: 2, height: size.height * 0.8)
                    }
                }
                
                // Umbrella (Red triangle)
                Path { path in
                    path.move(to: CGPoint(x: size.width * 0.5, y: size.height * 0.4))
                    path.addLine(to: CGPoint(x: size.width * 0.3, y: size.height * 0.6))
                    path.addLine(to: CGPoint(x: size.width * 0.7, y: size.height * 0.6))
                }
                .fill(Color.red)
                
                // Frog (Green)
                Circle().fill(Color.green).frame(width: 15).position(x: size.width * 0.2, y: size.height * 0.8)
            }
        }
    }
}
