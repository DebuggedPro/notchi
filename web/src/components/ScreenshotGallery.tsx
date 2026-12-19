"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import Image from "next/image";

interface Screenshot {
  src: string;
  alt: string;
  title: string;
  description: string;
}

const screenshots: Screenshot[] = [
  {
    src: "/screenshots/notchi-notch-collapsed.png",
    alt: "Notchi collapsed notch bar",
    title: "Collapsed Notch Bar",
    description: "The notch bar joins the MacBook camera cutout and shows the app name and battery.",
  },
  {
    src: "/screenshots/notchi-notch-expanded.png",
    alt: "Notchi expanded notch dashboard",
    title: "Expanded Dashboard",
    description: "Hover or click to open media controls, quick timers, battery, and live activities.",
  },
  {
    src: "/screenshots/notchi-settings-gestures.png",
    alt: "Notchi Corner Gestures settings",
    title: "Corner Gestures Settings",
    description: "Turn corner gestures on or off, pick trigger methods, and choose the action for each corner.",
  },
  {
    src: "/screenshots/notchi-settings-media.png",
    alt: "Notchi Media settings",
    title: "Media Settings",
    description: "Choose the music source, the player's left button, lyrics, and the per-app equalizer.",
  },
  {
    src: "/screenshots/notchi-welcome.png",
    alt: "Notchi welcome screen",
    title: "Welcome Screen",
    description: "First-launch setup guides you through permissions and customization.",
  },
];

export default function ScreenshotGallery() {
  const [activeIndex, setActiveIndex] = useState(0);
  const [isLightboxOpen, setIsLightboxOpen] = useState(false);

  return (
    <div className="w-full">
      {/* Main display */}
      <div className="relative">
        <motion.div
          className="relative aspect-[16/10] rounded-2xl overflow-hidden bg-black/50 backdrop-blur-sm border border-white/10 cursor-pointer"
          onClick={() => setIsLightboxOpen(true)}
          whileHover={{ scale: 1.02 }}
          transition={{ type: "spring", stiffness: 300, damping: 25 }}
        >
          <AnimatePresence mode="wait">
            <motion.div
              key={activeIndex}
              initial={{ opacity: 0, scale: 0.95 }}
              animate={{ opacity: 1, scale: 1 }}
              exit={{ opacity: 0, scale: 1.05 }}
              transition={{ type: "spring", stiffness: 300, damping: 25 }}
              className="absolute inset-0"
            >
              <Image
                src={screenshots[activeIndex].src}
                alt={screenshots[activeIndex].alt}
                fill
                className="object-contain p-2"
                priority={activeIndex === 0}
              />
            </motion.div>
          </AnimatePresence>

          {/* Gradient overlay */}
          <div className="absolute inset-x-0 bottom-0 h-24 bg-gradient-to-t from-black/60 to-transparent pointer-events-none" />

          {/* Title overlay */}
          <div className="absolute bottom-0 left-0 right-0 p-4">
            <h4 className="text-white font-semibold">{screenshots[activeIndex].title}</h4>
            <p className="text-white/60 text-sm mt-1">{screenshots[activeIndex].description}</p>
          </div>

          {/* Click hint */}
          <div className="absolute top-4 right-4 px-3 py-1.5 rounded-full bg-white/10 backdrop-blur-sm text-white/60 text-xs">
            Click to expand
          </div>
        </motion.div>

        {/* Navigation arrows */}
        <button
          className="absolute left-2 top-1/2 -translate-y-1/2 w-10 h-10 rounded-full bg-black/50 backdrop-blur-sm border border-white/20 flex items-center justify-center text-white/80 hover:bg-black/70 hover:text-white transition-colors"
          onClick={(e) => {
            e.stopPropagation();
            setActiveIndex((prev) => (prev === 0 ? screenshots.length - 1 : prev - 1));
          }}
        >
          <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 19l-7-7 7-7" />
          </svg>
        </button>
        <button
          className="absolute right-2 top-1/2 -translate-y-1/2 w-10 h-10 rounded-full bg-black/50 backdrop-blur-sm border border-white/20 flex items-center justify-center text-white/80 hover:bg-black/70 hover:text-white transition-colors"
          onClick={(e) => {
            e.stopPropagation();
            setActiveIndex((prev) => (prev === screenshots.length - 1 ? 0 : prev + 1));
          }}
        >
          <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 5l7 7-7 7" />
          </svg>
        </button>
      </div>

      {/* Thumbnails */}
      <div className="flex gap-3 mt-4 overflow-x-auto pb-2">
        {screenshots.map((screenshot, index) => (
          <motion.button
            key={screenshot.src}
            className={`relative flex-shrink-0 w-24 h-16 rounded-lg overflow-hidden border-2 transition-colors ${
              index === activeIndex
                ? "border-white/50"
                : "border-white/10 hover:border-white/30"
            }`}
            onClick={() => setActiveIndex(index)}
            whileHover={{ scale: 1.05 }}
            whileTap={{ scale: 0.95 }}
          >
            <Image
              src={screenshot.src}
              alt={screenshot.alt}
              fill
              className="object-cover"
            />
            {index === activeIndex && (
              <motion.div
                className="absolute inset-0 bg-white/10"
                layoutId="thumbnail-highlight"
              />
            )}
          </motion.button>
        ))}
      </div>

      {/* Lightbox */}
      <AnimatePresence>
        {isLightboxOpen && (
          <motion.div
            className="fixed inset-0 z-50 flex items-center justify-center bg-black/90 backdrop-blur-md"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={() => setIsLightboxOpen(false)}
          >
            <motion.div
              className="relative max-w-5xl max-h-[90vh] w-full h-full m-4"
              initial={{ scale: 0.9, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.9, opacity: 0 }}
              transition={{ type: "spring", stiffness: 300, damping: 25 }}
              onClick={(e) => e.stopPropagation()}
            >
              <Image
                src={screenshots[activeIndex].src}
                alt={screenshots[activeIndex].alt}
                fill
                className="object-contain"
              />

              {/* Close button */}
              <button
                className="absolute top-4 right-4 w-10 h-10 rounded-full bg-white/10 backdrop-blur-sm border border-white/20 flex items-center justify-center text-white hover:bg-white/20 transition-colors"
                onClick={() => setIsLightboxOpen(false)}
              >
                <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
                </svg>
              </button>

              {/* Navigation */}
              <button
                className="absolute left-4 top-1/2 -translate-y-1/2 w-12 h-12 rounded-full bg-white/10 backdrop-blur-sm border border-white/20 flex items-center justify-center text-white hover:bg-white/20 transition-colors"
                onClick={() => setActiveIndex((prev) => (prev === 0 ? screenshots.length - 1 : prev - 1))}
              >
                <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 19l-7-7 7-7" />
                </svg>
              </button>
              <button
                className="absolute right-4 top-1/2 -translate-y-1/2 w-12 h-12 rounded-full bg-white/10 backdrop-blur-sm border border-white/20 flex items-center justify-center text-white hover:bg-white/20 transition-colors"
                onClick={() => setActiveIndex((prev) => (prev === screenshots.length - 1 ? 0 : prev + 1))}
              >
                <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 5l7 7-7 7" />
                </svg>
              </button>

              {/* Caption */}
              <div className="absolute bottom-4 left-1/2 -translate-x-1/2 bg-black/70 backdrop-blur-sm rounded-lg px-6 py-3 text-center">
                <h4 className="text-white font-semibold">{screenshots[activeIndex].title}</h4>
                <p className="text-white/60 text-sm mt-1">{screenshots[activeIndex].description}</p>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
