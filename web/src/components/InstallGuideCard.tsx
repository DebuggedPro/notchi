"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import Image from "next/image";

interface InstallGuideCardProps {
  variant?: "full" | "compact";
  showTitle?: boolean;
  className?: string;
}

function CopyButton({ text, label }: { text: string; label: string }) {
  const [copied, setCopied] = useState(false);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      const textarea = document.createElement("textarea");
      textarea.value = text;
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand("copy");
      document.body.removeChild(textarea);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    }
  };

  return (
    <button
      onClick={handleCopy}
      className="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-medium text-[#3B82F6] bg-[#3B82F6]/10 hover:bg-[#3B82F6]/20 rounded-md transition-colors"
      aria-label={label}
    >
      {copied ? (
        <>
          <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
          </svg>
          Copied!
        </>
      ) : (
        <>
          <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M8 16H6a2 2 0 01-2-2V6a2 2 0 012-2h8a2 2 0 012 2v2m-6 12h8a2 2 0 002-2v-8a2 2 0 00-2-2h-8a2 2 0 00-2 2v8a2 2 0 002 2z" />
          </svg>
          Copy
        </>
      )}
    </button>
  );
}

export default function InstallGuideCard({
  variant = "full",
  showTitle = true,
  className = "",
}: InstallGuideCardProps) {
  const isCompact = variant === "compact";

  return (
    <div
      className={`bg-gradient-to-b from-[#E3F1FF] via-[#F4F7FA] to-[#FFF4E8] rounded-2xl overflow-hidden ${className}`}
    >
      <div className={isCompact ? "p-5" : "p-6 md:p-8"}>
        {showTitle && (
          <div className="flex items-center gap-3 mb-6">
            <div className="w-10 h-10 rounded-full bg-gradient-to-br from-blue-100 to-purple-100 flex items-center justify-center">
              <Image
                src="/icons/shield.png"
                alt=""
                width={24}
                height={24}
                className="w-6 h-6 object-contain"
              />
            </div>
            <div>
              <h3 className="text-lg font-semibold text-[#1D1D1F]">
                macOS Installation Guide
              </h3>
              <p className="text-sm text-[#6E6E73]">
                Quick 30-second setup
              </p>
            </div>
          </div>
        )}

        <div className="space-y-6">
          {/* Step 1: Install */}
          <div className="flex items-start gap-4">
            <span className="flex-shrink-0 w-7 h-7 rounded-full bg-[#3B82F6] text-white text-sm font-medium flex items-center justify-center">
              1
            </span>
            <div className="flex-1 min-w-0">
              <p className="text-[#1D1D1F] font-medium mb-1">Install Notchi</p>
              <p className="text-[#6E6E73] text-sm leading-relaxed">
                Open <code className="bg-white/80 px-1.5 py-0.5 rounded text-[#1D1D1F]">Notchi.dmg</code>, then drag{" "}
                <strong>Notchi</strong> into your <strong>Applications</strong> folder and open it.
              </p>
            </div>
          </div>

          {/* Step 2: If blocked */}
          <div className="flex items-start gap-4">
            <span className="flex-shrink-0 w-7 h-7 rounded-full bg-[#3B82F6] text-white text-sm font-medium flex items-center justify-center">
              2
            </span>
            <div className="flex-1 min-w-0">
              <p className="text-[#1D1D1F] font-medium mb-1">
                If macOS shows &ldquo;Notchi&rdquo; Not Opened
              </p>
              <div className="bg-white/70 rounded-xl p-4 mt-2">
                <ol className="space-y-2.5 text-sm text-[#6E6E73]">
                  <li className="flex items-start gap-2">
                    <span className="text-[#3B82F6] font-medium mt-0.5">a.</span>
                    <span>
                      Click <strong className="text-[#1D1D1F]">Done</strong> on the popup.
                    </span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#3B82F6] font-medium mt-0.5">b.</span>
                    <span>
                      Open <strong className="text-[#1D1D1F]">System Settings → Privacy & Security</strong>.
                    </span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#3B82F6] font-medium mt-0.5">c.</span>
                    <span>
                      Scroll to the bottom and click <strong className="text-[#1D1D1F]">Open Anyway</strong> next to{" "}
                      <code className="bg-[#F8F8FA] px-1.5 py-0.5 rounded">&ldquo;Notchi&rdquo; was blocked</code>.
                    </span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#3B82F6] font-medium mt-0.5">d.</span>
                    <span>
                      Click <strong className="text-[#1D1D1F]">Open</strong> to launch Notchi.{" "}
                      <span className="text-[#86868B]">(You only need to do this once.)</span>
                    </span>
                  </li>
                </ol>
              </div>
            </div>
          </div>

          {/* Alternative: Terminal */}
          <div className="flex items-start gap-4">
            <span className="flex-shrink-0 w-7 h-7 rounded-full bg-[#6E6E73] text-white text-xs font-medium flex items-center justify-center">
              Alt
            </span>
            <div className="flex-1 min-w-0">
              <p className="text-[#1D1D1F] font-medium mb-1">
                Alternative — One-line Terminal command
              </p>
              <div className="bg-[#1D1D1F] rounded-lg p-3 mt-2 overflow-x-auto">
                <div className="flex items-center justify-between gap-3">
                  <code className="text-[#10B981] text-sm font-mono whitespace-nowrap">
                    xattr -cr /Applications/Notchi.app
                  </code>
                  <CopyButton
                    text="xattr -cr /Applications/Notchi.app"
                    label="Copy terminal command"
                  />
                </div>
              </div>
              <p className="text-[#86868B] text-xs mt-2 italic">
                Or <code className="bg-white/80 px-1 py-0.5 rounded">xattr -cr ~/Downloads/Notchi.app</code> if you&apos;re opening it straight from Downloads.
              </p>
            </div>
          </div>
        </div>

        {/* Trust Banner */}
        <div className="mt-8 bg-gradient-to-r from-[#10B981]/10 to-[#3B82F6]/10 rounded-xl p-5 border border-[#10B981]/20">
          <div className="flex items-start gap-3">
            <div className="flex-shrink-0 w-8 h-8 rounded-full bg-white flex items-center justify-center">
              <Image
                src="/icons/open-source.png"
                alt=""
                width={20}
                height={20}
                className="w-5 h-5 object-contain"
              />
            </div>
            <div>
              <p className="text-[#1D1D1F] font-medium mb-1.5">
                Why does macOS show this? Is Notchi safe?
              </p>
              <p className="text-[#6E6E73] text-sm leading-relaxed">
                macOS shows this default notice for every early-access or indie macOS app that hasn&apos;t been notarized with an Apple Developer ID yet — it does <strong className="text-[#1D1D1F]">not</strong> mean the app is unsafe.
              </p>
              <div className="flex flex-wrap gap-4 mt-4">
                <div className="flex items-center gap-2 text-sm">
                  <span className="text-[#10B981]">✓</span>
                  <span className="text-[#1D1D1F] font-medium">100% open source</span>
                </div>
                <div className="flex items-center gap-2 text-sm">
                  <span className="text-[#10B981]">✓</span>
                  <span className="text-[#1D1D1F] font-medium">100% local on your Mac</span>
                </div>
                <div className="flex items-center gap-2 text-sm">
                  <span className="text-[#10B981]">✓</span>
                  <span className="text-[#1D1D1F] font-medium">Zero telemetry</span>
                </div>
              </div>
              <p className="text-[#86868B] text-sm mt-3">
                Every line of code is inspectable on{" "}
                <a
                  href="https://github.com/DebuggedPro/notchi"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-[#3B82F6] hover:underline"
                >
                  GitHub
                </a>
                . Notchi never uploads your files or screen data.
              </p>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export function InstallGuideCompact({ className = "" }: { className?: string }) {
  const [isExpanded, setIsExpanded] = useState(false);

  return (
    <div className={className}>
      <button
        onClick={() => setIsExpanded(!isExpanded)}
        className="w-full text-left bg-[#F8F8FA] hover:bg-[#F0F0F2] rounded-xl p-4 transition-colors"
      >
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-3">
            <Image
              src="/icons/shield.png"
              alt=""
              width={24}
              height={24}
              className="w-6 h-6 object-contain"
            />
            <span className="text-[#1D1D1F] font-medium">
              First-time macOS install guide
            </span>
          </div>
          <motion.svg
            className="w-5 h-5 text-[#6E6E73]"
            fill="none"
            stroke="currentColor"
            viewBox="0 0 24 24"
            animate={{ rotate: isExpanded ? 180 : 0 }}
            transition={{ duration: 0.2 }}
          >
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 9l-7 7-7-7" />
          </motion.svg>
        </div>
      </button>

      <AnimatePresence>
        {isExpanded && (
          <motion.div
            initial={{ height: 0, opacity: 0 }}
            animate={{ height: "auto", opacity: 1 }}
            exit={{ height: 0, opacity: 0 }}
            transition={{ duration: 0.2 }}
            className="overflow-hidden"
          >
            <div className="pt-4">
              <InstallGuideCard variant="compact" showTitle={false} />
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
