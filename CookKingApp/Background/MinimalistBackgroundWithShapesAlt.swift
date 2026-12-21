//
//  MinimalistBackgroundWithShapesAlt.swift
//  CookKingApp
//
//  Created by STDC_5 on 17/12/2024.
//

import SwiftUI

struct MinimalistBackgroundWithShapesAlt: View {
    var body: some View {
        ZStack {
            // Linear gradient background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.orange.opacity(0.7),
                    Color.page.opacity(0.8)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea() // Full-screen background

            // Overlay shapes
            ZStack {
                // Large translucent ellipse
                Ellipse()
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 350, height: 500)
                    .rotationEffect(.degrees(-30))
                    .offset(x: -100, y: -250) // Positioned top-left
                
                // Smaller white ellipse
                Ellipse()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: 200, height: 300)
                    .offset(x: 120, y: -200) // Positioned top-right

                // Soft trapezoid for contrast
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color.black.opacity(0.1))
                    .frame(width: 250, height: 150)
                    .rotationEffect(.degrees(15))
                    .offset(x: -50, y: 200) // Positioned bottom-left

                // Accent circle at bottom-right
                Circle()
                    .fill(Color.orange.opacity(0.4))
                    .frame(width: 100, height: 100)
                    .offset(x: 150, y: 250)
            }
        }
    }
}

#Preview {
    MinimalistBackgroundWithShapesAlt()
}
