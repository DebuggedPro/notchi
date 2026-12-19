"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";

const faqs = [
  {
    question: "What is Notchi?",
    answer:
      "Notchi is a macOS app that transforms your MacBook notch into a live dashboard. It shows media controls, timers, battery status, weather, and more. It also adds corner gestures to quickly close tabs, windows, and apps.",
  },
  {
    question: "Is Notchi free?",
    answer:
      "Yes, Notchi is free and open source. You can download it from GitHub and use it without any payment or subscription.",
  },
  {
    question: "Which Macs does Notchi support?",
    answer:
      "Notchi works on any MacBook Pro or MacBook Air with a notch (M1 Pro/Max/Ultra chips and later). It requires macOS 14 Sonoma or later.",
  },
  {
    question: "Why does Notchi need Accessibility permission?",
    answer:
      "Accessibility permission is only needed for corner gestures that close tabs (⌘W) or minimize windows. Quitting apps, hiding apps, and all dashboard features work without it.",
  },
  {
    question: "What is Notchi Portal?",
    answer:
      "Notchi Portal is a companion iPhone app that lets you transfer photos, videos, and files directly to your Mac over local Wi-Fi. No cloud upload required—everything stays on your devices.",
  },
  {
    question: "Is Notchi safe to use?",
    answer:
      "Yes. Notchi is open source, so you can inspect the code yourself. It doesn't collect any data, doesn't require an internet connection, and stores all settings locally.",
  },
  {
    question: "Why does macOS say it can't verify the app?",
    answer:
      "Notchi is ad-hoc signed but not notarized with Apple. Right-click the app, choose Open, and confirm Open in the dialog. You only need to do this once.",
  },
];

export default function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(null);

  return (
    <div className="space-y-3">
      {faqs.map((faq, index) => (
        <motion.div
          key={index}
          className="bg-[#F8F8FA] rounded-2xl overflow-hidden"
          initial={false}
        >
          <button
            className="w-full px-6 py-5 flex items-center justify-between text-left"
            onClick={() => setOpenIndex(openIndex === index ? null : index)}
          >
            <span className="text-[#1D1D1F] font-medium pr-4">{faq.question}</span>
            <motion.span
              className="text-[#86868B] flex-shrink-0"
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
                  strokeWidth={2}
                  d="M12 6v12m6-6H6"
                />
              </svg>
            </motion.span>
          </button>
          <AnimatePresence initial={false}>
            {openIndex === index && (
              <motion.div
                initial={{ height: 0, opacity: 0 }}
                animate={{ height: "auto", opacity: 1 }}
                exit={{ height: 0, opacity: 0 }}
                transition={{ duration: 0.2, ease: "easeInOut" }}
              >
                <div className="px-6 pb-5">
                  <p className="text-[#6E6E73] text-sm leading-relaxed">{faq.answer}</p>
                </div>
              </motion.div>
            )}
          </AnimatePresence>
        </motion.div>
      ))}
    </div>
  );
}
