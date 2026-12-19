import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import "./globals.css";
import Header from "@/components/Header";
import Footer from "@/components/Footer";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#fdfcfa",
};

export const metadata: Metadata = {
  metadataBase: new URL("https://github.com/DebuggedPro/notchi"),
  title: {
    default: "Notchi — Live Dashboard in Your MacBook Notch",
    template: "%s · Notchi",
  },
  description:
    "Notchi transforms the MacBook notch into a live dashboard with media controls, timers, battery status, and powerful corner gestures. Includes Notchi Portal for iPhone-to-Mac file transfer.",
  keywords: [
    "Notchi",
    "MacBook notch",
    "macOS notch app",
    "Dynamic Island Mac",
    "corner gestures",
    "Mac menu bar",
    "iPhone to Mac transfer",
    "Notchi Portal",
    "macOS utility",
    "Debugged Pro",
  ],
  authors: [{ name: "Debugged Pro" }],
  creator: "Debugged Pro",
  publisher: "Debugged Pro",
  robots: "index, follow",
  openGraph: {
    type: "website",
    locale: "en_US",
    url: "https://github.com/DebuggedPro/notchi",
    title: "Notchi — Live Dashboard in Your MacBook Notch",
    description:
      "Transform your MacBook notch into a live dashboard with media controls, timers, and powerful corner gestures.",
    siteName: "Notchi",
    images: [
      {
        url: "/og-icon.png",
        width: 1024,
        height: 1024,
        alt: "Notchi App Icon",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: "Notchi — Live Dashboard in Your MacBook Notch",
    description:
      "Transform your MacBook notch into a live dashboard with media controls, timers, and powerful corner gestures.",
    images: ["/og-icon.png"],
  },
  icons: {
    icon: "/icon.png",
    apple: "/icon.png",
  },
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable} antialiased`}
    >
      <body className="min-h-screen flex flex-col">
        <Header />
        <main className="flex-1 pt-16">{children}</main>
        <Footer />
      </body>
    </html>
  );
}
