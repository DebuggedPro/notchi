import type { Metadata } from "next";
import { Inter } from "next/font/google";
import "./globals.css";
import Header from "@/components/Header";
import Footer from "@/components/Footer";
import InstallModal from "@/components/InstallModal";
import { MascotProvider } from "@/lib/mascotContext";
import { DownloadModalProvider } from "@/lib/downloadModalContext";

const inter = Inter({
  subsets: ["latin"],
  variable: "--font-inter",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL("https://notchi.app"),
  title: "Notchi – Your MacBook notch, finally alive",
  description:
    "Transform your MacBook notch into a live dashboard with media controls, timers, battery status, and powerful corner gestures. Free and open source.",
  keywords: [
    "macOS",
    "MacBook",
    "notch",
    "dashboard",
    "menu bar",
    "corner gestures",
    "media controls",
  ],
  openGraph: {
    title: "Notchi – Your MacBook notch, finally alive",
    description:
      "Transform your MacBook notch into a live dashboard with media controls, timers, battery status, and powerful corner gestures.",
    type: "website",
    images: ["/og-image.png"],
  },
  twitter: {
    card: "summary_large_image",
    title: "Notchi – Your MacBook notch, finally alive",
    description:
      "Transform your MacBook notch into a live dashboard with media controls, timers, battery status, and powerful corner gestures.",
    images: ["/og-image.png"],
  },
  icons: {
    icon: [
      { url: "/favicon.svg", type: "image/svg+xml" },
      { url: "/favicon.ico", sizes: "32x32" },
      {
        url: "/brand/notchi-app-icon.png",
        type: "image/png",
        media: "(prefers-color-scheme: light)",
      },
      {
        url: "/brand/notchi-app-icon-dark.png",
        type: "image/png",
        media: "(prefers-color-scheme: dark)",
      },
    ],
    apple: "/apple-touch-icon.png",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={`${inter.variable} overflow-x-clip`}>
      <body className="overflow-x-clip antialiased">
        <DownloadModalProvider>
          <MascotProvider>
            <Header />
            <main className="overflow-x-clip">{children}</main>
            <Footer />
            <InstallModal />
          </MascotProvider>
        </DownloadModalProvider>
      </body>
    </html>
  );
}
