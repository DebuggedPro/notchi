"use client";

import Link from "next/link";
import Image from "next/image";

interface FooterLink {
  name: string;
  href: string;
  download?: string;
}

const footerLinks: {
  product: FooterLink[];
  download: FooterLink[];
  resources: FooterLink[];
} = {
  product: [
    { name: "Features", href: "/features" },
    { name: "How it works", href: "/how-it-works" },
    { name: "Changelog", href: "/changelog" },
    { name: "Docs", href: "/docs" },
    { name: "About", href: "/about" },
  ],
  download: [
    { name: "macOS", href: "/downloads/Notchi.dmg", download: "Notchi.dmg" },
    { name: "iPhone", href: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa" },
    { name: "All releases", href: "https://github.com/DebuggedPro/notchi/releases" },
  ],
  resources: [
    { name: "GitHub", href: "https://github.com/DebuggedPro/notchi" },
    { name: "Report issue", href: "https://github.com/DebuggedPro/notchi/issues" },
  ],
};

function SocialButton({ href, label, children }: { href: string; label: string; children: React.ReactNode }) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={label}
      className="w-10 h-10 rounded-full border border-black/10 flex items-center justify-center text-[#6E6E73] hover:text-[#1D1D1F] hover:border-black/20 transition-colors"
    >
      {children}
    </a>
  );
}

export default function Footer() {
  return (
    <footer className="footer-container mt-20 pt-16 pb-8 relative">
      {/* Pastel glow at bottom */}
      <div className="footer-glow" />
      
      <div className="section-container relative z-10">
        {/* Top row: Logo + tagline | Social icons */}
        <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-6 mb-12">
          <div className="flex items-center gap-3">
            <Image
              src="/brand/notchi-horizontal-primary.svg"
              alt="Notchi"
              width={100}
              height={22}
              className="h-5 w-auto"
            />
            <span className="text-[#6E6E73] text-sm">Your notch, finally alive.</span>
          </div>
          
          <div className="flex items-center gap-2">
            <span className="text-[#86868B] text-sm mr-2">Follow along</span>
            <SocialButton href="https://github.com/DebuggedPro/notchi" label="GitHub">
              <svg className="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
                <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z" />
              </svg>
            </SocialButton>
            <SocialButton href="https://x.com/debuggedpro" label="X/Twitter">
              <svg className="w-4 h-4" fill="currentColor" viewBox="0 0 24 24">
                <path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z" />
              </svg>
            </SocialButton>
          </div>
        </div>

        {/* Link columns */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-8 mb-16">
          <div>
            <h4 className="text-sm font-semibold text-[#1D1D1F] mb-4">Product</h4>
            <ul className="space-y-3">
              {footerLinks.product.map((link) => (
                <li key={link.name}>
                  <Link
                    href={link.href}
                    className="text-sm text-[#6E6E73] hover:text-[#1D1D1F] transition-colors"
                  >
                    {link.name}
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h4 className="text-sm font-semibold text-[#1D1D1F] mb-4">Download</h4>
            <ul className="space-y-3">
              {footerLinks.download.map((link) => (
                <li key={link.name}>
                  <a
                    href={link.href}
                    {...("download" in link && link.download ? { download: link.download } : { target: "_blank", rel: "noopener noreferrer" })}
                    className="text-sm text-[#6E6E73] hover:text-[#1D1D1F] transition-colors"
                  >
                    {link.name}
                  </a>
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h4 className="text-sm font-semibold text-[#1D1D1F] mb-4">Resources</h4>
            <ul className="space-y-3">
              {footerLinks.resources.map((link) => (
                <li key={link.name}>
                  <a
                    href={link.href}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-sm text-[#6E6E73] hover:text-[#1D1D1F] transition-colors"
                  >
                    {link.name}
                  </a>
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h4 className="text-sm font-semibold text-[#1D1D1F] mb-4">Support</h4>
            <ul className="space-y-3">
              <li>
                <a
                  href="https://github.com/DebuggedPro/notchi/issues"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-sm text-[#6E6E73] hover:text-[#1D1D1F] transition-colors"
                >
                  Report a bug
                </a>
              </li>
              <li>
                <a
                  href="https://github.com/DebuggedPro/notchi/discussions"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-sm text-[#6E6E73] hover:text-[#1D1D1F] transition-colors"
                >
                  Discussions
                </a>
              </li>
            </ul>
          </div>
        </div>

        {/* Giant wordmark */}
        <div className="overflow-hidden -mx-6 md:-mx-10 lg:-mx-[72px]">
          <div className="footer-wordmark text-center px-4">
            Notchi
          </div>
        </div>

        {/* Copyright */}
        <div className="text-center mt-8 pt-6 border-t border-black/5">
          <p className="text-sm text-[#86868B]">
            © 2026 Debugged Pro. Made for people who use their notch.
          </p>
        </div>
      </div>
    </footer>
  );
}
