# Notchi Showcase Website

An interactive showcase website for [Notchi](https://github.com/DebuggedPro/notchi) built with Next.js (App Router), TypeScript, Tailwind CSS, and Framer Motion.

## Features

- **Interactive Live Notch Demo**: Hover or click to expand the notch bar into a full dashboard with media controls, timers, battery status, and more
- **Theme Switcher**: Preview Liquid Glass, Dark, and Light appearances
- **Corner Gestures Showcase**: Interactive 4-corner visualization of Notchi's gesture system
- **Portal Demo**: Animated iPhone-to-Mac file transfer demonstration
- **Screenshot Gallery**: Browse real app screenshots with lightbox support
- **5-Band EQ Visualization**: Interactive equalizer curve preview
- **Download Section**: Direct links to v0.1.1 releases with installation instructions

## Tech Stack

- **Framework**: Next.js 16 with App Router
- **Language**: TypeScript
- **Styling**: Tailwind CSS v4
- **Animations**: Framer Motion
- **Fonts**: Geist Sans & Mono

## Development

```bash
# Install dependencies
npm install

# Start development server
npm run dev

# Build for production
npm run build

# Start production server
npm start

# Run linting
npm run lint
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

## Project Structure

```
web/
├── src/
│   ├── app/
│   │   ├── layout.tsx      # Root layout with metadata
│   │   ├── page.tsx        # Main page with all sections
│   │   └── globals.css     # Global styles and utilities
│   └── components/
│       ├── Header.tsx          # Navigation header
│       ├── Footer.tsx          # Footer with links
│       ├── NotchDemo.tsx       # Interactive notch bar demo
│       ├── CornerGesturesDemo.tsx # Corner gestures visualization
│       ├── FeatureCard.tsx     # Feature card component
│       ├── EQVisualization.tsx # Interactive equalizer
│       ├── PortalDemo.tsx      # iPhone-Mac transfer demo
│       ├── ScreenshotGallery.tsx # Screenshot carousel
│       └── DownloadSection.tsx # Download links and instructions
├── public/
│   ├── icon.png            # App icon
│   ├── og-icon.png         # Open Graph image
│   └── screenshots/        # App screenshots
└── package.json
```

## License

Part of the [Notchi](https://github.com/DebuggedPro/notchi) project by Debugged Pro.
