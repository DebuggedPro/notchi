"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";

interface FAQItem {
  question: string;
  answer: string;
}

const faqItems: FAQItem[] = [
  {
    question: "What macOS version does Notchi require?",
    answer: "Notchi requires macOS 14 (Sonoma) or later. The notch layout is designed for MacBooks with a hardware notch; on other displays the bar sits at the top center of the screen.",
  },
  {
    question: "Why does Notchi need Accessibility permission?",
    answer: "Accessibility permission is needed for corner gestures that close tabs or windows, minimize windows, or dismiss dialogs. Quitting or hiding an app does not need this permission.",
  },
  {
    question: "How does Notchi Portal transfer files?",
    answer: "Notchi Portal transfers files directly between your iPhone and Mac over your local Wi-Fi network using Bonjour discovery. Nothing is uploaded to any cloud server. Files are saved to ~/Downloads/Notchi Portal.",
  },
  {
    question: "Why can't I install the iOS app?",
    answer: "The iOS IPA is development-signed with the Debugged Pro team and only installs on registered devices. For other iPhones, open Notchi.xcworkspace in Xcode, select your own Apple ID or team for the Portal target, and build it on your device.",
  },
  {
    question: "Is my data stored on a server?",
    answer: "No. Everything stays on your Mac. Face data for Face Unlock is stored only as a Vision feature print in the Keychain. Lock screen password is stored as a PBKDF2-SHA256 hash in the Keychain.",
  },
  {
    question: "How do I bypass Gatekeeper for the macOS app?",
    answer: "The app is ad-hoc signed and not notarized. Right-click Notchi.app, choose Open, then confirm Open in the dialog. You only need to do this once.",
  },
];

export default function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(null);

  return (
    <div className="max-w-2xl mx-auto">
      {faqItems.map((item, index) => (
        <div key={index} className="faq-item">
          <button
            className="w-full py-5 flex items-center justify-between text-left"
            onClick={() => setOpenIndex(openIndex === index ? null : index)}
          >
            <span className="text-[var(--color-text-primary)] font-medium pr-4">
              {item.question}
            </span>
            <motion.span
              className="flex-shrink-0 text-[var(--color-text-tertiary)]"
              animate={{ rotate: openIndex === index ? 45 : 0 }}
              transition={{ duration: 0.2 }}
            >
              <svg
                className="w-5 h-5"
                fill="none"
                stroke="currentColor"
                viewBox="0 0 24 24"
              >
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  strokeWidth={1.5}
                  d="M12 4v16m8-8H4"
                />
              </svg>
            </motion.span>
          </button>
          <AnimatePresence>
            {openIndex === index && (
              <motion.div
                initial={{ height: 0, opacity: 0 }}
                animate={{ height: "auto", opacity: 1 }}
                exit={{ height: 0, opacity: 0 }}
                transition={{ duration: 0.2 }}
                className="overflow-hidden"
              >
                <p className="pb-5 text-[var(--color-text-secondary)] text-sm leading-relaxed">
                  {item.answer}
                </p>
              </motion.div>
            )}
          </AnimatePresence>
        </div>
      ))}
    </div>
  );
}
