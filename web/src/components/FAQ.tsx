"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { playAccordionToggle, playHoverTick } from "@/lib/sound";

interface FAQItem {
  question: string;
  answer: string;
}

const FAQ_ITEMS: FAQItem[] = [
  {
    question: "Is Notchi really free?",
    answer:
      "Yes! Notchi is 100% free and open source under the MIT license. No subscriptions, no in-app purchases, no ads, no tracking. The full source code is available on GitHub.",
  },
  {
    question: "Which Macs are supported?",
    answer:
      "Notchi works on any Mac running macOS 14 (Sonoma) or later. While the notch layout is optimized for MacBooks with the hardware notch (2021 and later), it also works beautifully on other Macs where it appears as a floating bar at the top.",
  },
  {
    question: "Do corner gestures work with all apps?",
    answer:
      "Corner gestures work with most apps. For gestures that close tabs or windows (like Cmd+W), you'll need to grant Accessibility permission. Quitting or hiding apps doesn't require any special permissions. Apps with unsaved changes will still prompt before closing.",
  },
  {
    question: "How does iPhone file transfer work?",
    answer:
      "Notchi Portal uses local Wi-Fi or peer-to-peer connections for direct file transfer between your iPhone and Mac. Nothing is uploaded to any server — files transfer directly between devices on your local network. Both devices need to be paired via QR code first.",
  },
  {
    question: "Is my data safe?",
    answer:
      "Absolutely. Notchi stores all data locally on your device. Face ID data for the lock screen is stored only in your Mac's Keychain. No analytics, no telemetry, no cloud services. The app doesn't even have network capabilities except for the local Portal transfers.",
  },
  {
    question: "Why isn't the app notarized?",
    answer:
      "Notchi is ad-hoc signed but not Apple notarized to keep it free and open. When you first open it, right-click the app, choose 'Open', then confirm. This is a one-time step.",
  },
];

function FAQAccordion({ item, isOpen, onToggle, index }: {
  item: FAQItem;
  isOpen: boolean;
  onToggle: () => void;
  index: number;
}) {
  const handleClick = () => {
    playAccordionToggle(!isOpen);
    onToggle();
  };

  return (
    <motion.div
      initial={{ opacity: 0, y: 20 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true }}
      transition={{ delay: index * 0.05, duration: 0.4 }}
      className="glass rounded-2xl overflow-hidden"
    >
      <button
        onClick={handleClick}
        onMouseEnter={playHoverTick}
        className="w-full p-6 text-left flex items-center justify-between gap-4"
      >
        <span className="text-lg font-medium text-ink">{item.question}</span>
        <motion.div
          animate={{ rotate: isOpen ? 45 : 0 }}
          transition={{ duration: 0.2 }}
          className="flex-shrink-0 w-6 h-6 rounded-full bg-ink/5 flex items-center justify-center"
        >
          <img src="/icons/plus.svg" alt="" className="w-4 h-4" />
        </motion.div>
      </button>

      <AnimatePresence>
        {isOpen && (
          <motion.div
            initial={{ height: 0, opacity: 0 }}
            animate={{ height: "auto", opacity: 1 }}
            exit={{ height: 0, opacity: 0 }}
            transition={{ type: "spring", duration: 0.4, bounce: 0 }}
            className="overflow-hidden"
          >
            <p className="px-6 pb-6 text-ink-light leading-relaxed">
              {item.answer}
            </p>
          </motion.div>
        )}
      </AnimatePresence>
    </motion.div>
  );
}

export function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section className="py-24 sm:py-32 px-4 sm:px-6">
      <div className="max-w-3xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.6 }}
          className="text-center mb-12"
        >
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-purple-100/80 text-purple-600 text-sm font-medium mb-4">
            <img src="/icons/help-circle.svg" alt="" className="w-4 h-4" />
            FAQ
          </div>
          <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-ink mb-4">
            Questions & Answers
          </h2>
        </motion.div>

        <div className="space-y-3">
          {FAQ_ITEMS.map((item, index) => (
            <FAQAccordion
              key={index}
              item={item}
              index={index}
              isOpen={openIndex === index}
              onToggle={() =>
                setOpenIndex(openIndex === index ? null : index)
              }
            />
          ))}
        </div>
      </div>
    </section>
  );
}
