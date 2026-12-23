//
//  MinimalistBackgroundWithShapes.swift
//  CookKingApp
//
//  Created by STDC_5 on 17/12/2024.
//

import SwiftUI

struct MinimalistBackgroundWithShapes: View {
    var body: some View {
        ZStack {
            // Linear gradient background
            LinearGradient(
                gradient: Gradient(colors: [
//                    Color.orange.opacity(0.8),
                    Color.page.opacity(0.9),
//                    Color.black.opacity(0.8)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea() // Full-screen background
            
            // Overlay shapes
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.3)) // Soft orange circle
                    .frame(width: 300, height: 300) // Adjust size
                    .offset(x: -100, y: -200) // Top-left position

                Circle()
                    .fill(Color.primary.opacity(0.12)) // Subtle dark circle, light in dark mode
                    .frame(width: 400, height: 400) // Adjust size
                    .offset(x: 150, y: 250) // Bottom-right position
                
                RoundedRectangle(cornerRadius: 50)
                    .fill(Color.orange.opacity(0.12)) // Subtle rectangle shape
                    .frame(width: 200, height: 300) // Adjust size
                    .rotationEffect(.degrees(30)) // Rotate slightly for design
                    .offset(x: 100, y: -100) // Adjust position
            }
        }
    }
}

#Preview {
    MinimalistBackgroundWithShapes()
}
