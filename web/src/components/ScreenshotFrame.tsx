"use client";

import { motion } from "framer-motion";
import Image from "next/image";

interface ScreenshotFrameProps {
  src: string;
  alt: string;
  caption?: string;
  className?: string;
  priority?: boolean;
}

export default function ScreenshotFrame({
  src,
  alt,
  caption,
  className = "",
  priority = false,
}: ScreenshotFrameProps) {
  return (
    <motion.figure
      className={`relative ${className}`}
      initial={{ opacity: 0, y: 20 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-50px" }}
      transition={{ duration: 0.5, ease: "easeOut" }}
    >
      {/* macOS-style window frame */}
      <div className="relative rounded-xl overflow-hidden bg-[var(--color-card-bg)] border border-[var(--color-border)] shadow-xl">
        {/* Window title bar */}
        <div className="flex items-center gap-2 px-4 py-2.5 bg-gradient-to-b from-gray-100 to-gray-50 dark:from-gray-800 dark:to-gray-900 border-b border-[var(--color-border)]">
          <div className="flex gap-1.5">
            <div className="w-3 h-3 rounded-full bg-red-500" />
            <div className="w-3 h-3 rounded-full bg-yellow-500" />
            <div className="w-3 h-3 rounded-full bg-green-500" />
          </div>
          <span className="flex-1 text-center text-xs text-[var(--color-text-tertiary)] font-medium">
            Notchi
          </span>
          <div className="w-12" />
        </div>
        
        {/* Screenshot content */}
        <div className="relative">
          <Image
            src={src}
            alt={alt}
            width={1200}
            height={800}
            className="w-full h-auto"
            priority={priority}
          />
        </div>
      </div>

      {/* Caption */}
      {caption && (
        <figcaption className="mt-3 text-center text-sm text-[var(--color-text-secondary)]">
          {caption}
        </figcaption>
      )}
    </motion.figure>
  );
}

export function NotchScreenshotPair({
  collapsedSrc,
  expandedSrc,
  className = "",
}: {
  collapsedSrc: string;
  expandedSrc: string;
  className?: string;
}) {
  return (
    <div className={`grid md:grid-cols-2 gap-6 ${className}`}>
      <motion.div
        initial={{ opacity: 0, x: -20 }}
        whileInView={{ opacity: 1, x: 0 }}
        viewport={{ once: true }}
        transition={{ duration: 0.5 }}
      >
        <div className="rounded-2xl overflow-hidden bg-gradient-to-br from-slate-900 to-slate-800 p-4 shadow-2xl">
          <Image
            src={collapsedSrc}
            alt="Notchi collapsed notch bar"
            width={600}
            height={100}
            className="w-full h-auto rounded-lg"
          />
        </div>
        <p className="mt-3 text-center text-sm text-[var(--color-text-secondary)]">
          Collapsed notch bar
        </p>
      </motion.div>

      <motion.div
        initial={{ opacity: 0, x: 20 }}
        whileInView={{ opacity: 1, x: 0 }}
        viewport={{ once: true }}
        transition={{ duration: 0.5, delay: 0.1 }}
      >
        <div className="rounded-2xl overflow-hidden bg-gradient-to-br from-slate-900 to-slate-800 p-4 shadow-2xl">
          <Image
            src={expandedSrc}
            alt="Notchi expanded dashboard"
            width={600}
            height={300}
            className="w-full h-auto rounded-lg"
          />
        </div>
        <p className="mt-3 text-center text-sm text-[var(--color-text-secondary)]">
          Expanded dashboard
        </p>
      </motion.div>
    </div>
  );
}

export function SettingsScreenshot({
  src,
  alt,
  title,
  description,
  className = "",
}: {
  src: string;
  alt: string;
  title: string;
  description: string;
  className?: string;
}) {
  return (
    <motion.div
      className={`card-elevated overflow-hidden ${className}`}
      initial={{ opacity: 0, y: 30 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-50px" }}
      transition={{ duration: 0.5 }}
    >
      <Image
        src={src}
        alt={alt}
        width={800}
        height={600}
        className="w-full h-auto"
      />
      <div className="p-5">
        <h4 className="text-[var(--color-text-primary)] font-semibold mb-1">
          {title}
        </h4>
        <p className="text-[var(--color-text-secondary)] text-sm">
          {description}
        </p>
      </div>
    </motion.div>
  );
}
