import type { Metadata } from "next";
import "./globals.css";
import { MascotProvider } from "@/lib/mascotContext";

export const metadata: Metadata = {
  title: "Notchi - Turn Your MacBook Notch Into a Live Dashboard",
  description:
    "Notchi transforms the MacBook notch into a live dashboard with corner gestures and iPhone file transfer. 100% free and open source.",
  keywords: [
    "macOS",
    "MacBook",
    "notch",
    "dashboard",
    "corner gestures",
    "file transfer",
    "open source",
  ],
  authors: [{ name: "Debugged Pro" }],
  openGraph: {
    title: "Notchi - Turn Your MacBook Notch Into a Live Dashboard",
    description:
      "Transform your MacBook notch into a live dashboard with media controls, corner gestures, and iPhone file transfer.",
    type: "website",
  },
  twitter: {
    card: "summary_large_image",
    title: "Notchi - MacBook Notch Dashboard",
    description:
      "Transform your MacBook notch into a live dashboard. 100% free and open source.",
  },
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link
          rel="preconnect"
          href="https://fonts.gstatic.com"
          crossOrigin="anonymous"
        />
        <link
          href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap"
          rel="stylesheet"
        />
      </head>
      <body className="antialiased">
        <MascotProvider>{children}</MascotProvider>
      </body>
    </html>
  );
}
