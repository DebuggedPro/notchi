"use client";

import Link from "next/link";
import NotchiLogo from "./NotchiLogo";

const footerLinks = {
  product: [
    { name: "Features", href: "/features" },
    { name: "How it works", href: "/how-it-works" },
    { name: "Changelog", href: "/changelog" },
    { name: "Docs", href: "/docs" },
  ],
  download: [
    { name: "macOS", href: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip" },
    { name: "iPhone", href: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa" },
    { name: "All releases", href: "https://github.com/DebuggedPro/notchi/releases" },
  ],
  resources: [
    { name: "GitHub", href: "https://github.com/DebuggedPro/notchi" },
    { name: "Report issue", href: "https://github.com/DebuggedPro/notchi/issues" },
  ],
};

export default function Footer() {
  return (
    <footer className="border-t border-[var(--color-border)] bg-[var(--color-bg-primary)]">
      <div className="max-w-6xl mx-auto px-6 py-16">
        <div className="grid grid-cols-2 md:grid-cols-4 gap-8 md:gap-12">
          {/* Brand */}
          <div className="col-span-2 md:col-span-1">
            <Link href="/" className="inline-block">
              <NotchiLogo size="md" />
            </Link>
            <p className="mt-4 text-sm text-[var(--color-text-tertiary)] max-w-xs">
              A macOS app that turns your MacBook notch into a live dashboard with corner gestures and iPhone file transfer.
            </p>
          </div>

          {/* Product */}
          <div>
            <h4 className="text-sm font-semibold text-[var(--color-text-primary)] mb-4">
              Product
            </h4>
            <ul className="space-y-3">
              {footerLinks.product.map((link) => (
                <li key={link.name}>
                  <Link
                    href={link.href}
                    className="text-sm text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] transition-colors"
                  >
                    {link.name}
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          {/* Download */}
          <div>
            <h4 className="text-sm font-semibold text-[var(--color-text-primary)] mb-4">
              Download
            </h4>
            <ul className="space-y-3">
              {footerLinks.download.map((link) => (
                <li key={link.name}>
                  <a
                    href={link.href}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-sm text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] transition-colors"
                  >
                    {link.name}
                  </a>
                </li>
              ))}
            </ul>
          </div>

          {/* Resources */}
          <div>
            <h4 className="text-sm font-semibold text-[var(--color-text-primary)] mb-4">
              Resources
            </h4>
            <ul className="space-y-3">
              {footerLinks.resources.map((link) => (
                <li key={link.name}>
                  <a
                    href={link.href}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-sm text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] transition-colors"
                  >
                    {link.name}
                  </a>
                </li>
              ))}
            </ul>
          </div>
        </div>

        {/* Bottom bar */}
        <div className="mt-12 pt-8 border-t border-[var(--color-border)] flex flex-col sm:flex-row items-center justify-between gap-4">
          <p className="text-sm text-[var(--color-text-tertiary)]">
            © 2026 Debugged Pro. Made for people who use their notch.
          </p>
          <p className="text-sm text-[var(--color-text-tertiary)]">
            Built with SwiftUI, AppKit, and Network.framework
          </p>
        </div>
      </div>
    </footer>
  );
}
