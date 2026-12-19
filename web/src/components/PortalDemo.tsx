"use client";

import { useState, useEffect } from "react";
import { motion, AnimatePresence } from "framer-motion";

export default function PortalDemo() {
  const [isTransferring, setIsTransferring] = useState(false);
  const [progress, setProgress] = useState(0);
  const [isPaired, setIsPaired] = useState(false);

  useEffect(() => {
    if (isTransferring && progress < 100) {
      const timer = setTimeout(() => {
        setProgress((prev) => Math.min(100, prev + 5));
      }, 80);
      return () => clearTimeout(timer);
    } else if (progress >= 100) {
      setTimeout(() => {
        setIsTransferring(false);
        setProgress(0);
      }, 1500);
    }
  }, [isTransferring, progress]);

  const handleTransfer = () => {
    if (!isPaired) {
      setIsPaired(true);
      return;
    }
    setIsTransferring(true);
    setProgress(0);
  };

  return (
    <div className="card-elevated p-8 max-w-xl mx-auto">
      <div className="flex items-center justify-center gap-6 md:gap-10">
        {/* iPhone */}
        <motion.div
          className="relative"
          animate={{ x: isPaired ? 0 : -10 }}
          transition={{ type: "spring", stiffness: 300, damping: 25 }}
        >
          <div className="relative w-20 md:w-24 h-40 md:h-48 bg-gradient-to-b from-gray-800 to-gray-900 rounded-[20px] p-1 shadow-xl">
            <div className="absolute top-1.5 left-1/2 -translate-x-1/2 w-12 h-4 bg-black rounded-full z-10" />
            <div className="relative w-full h-full bg-gradient-to-br from-slate-800 to-slate-900 rounded-[16px] overflow-hidden">
              <div className="p-2 pt-6">
                <div className="text-center">
                  <span className="text-2xl">📱</span>
                  <p className="text-white/80 text-[10px] mt-1 font-medium">Notchi Portal</p>
                </div>
                <div className="mt-3 space-y-1">
                  {["photo.jpg", "video.mp4"].map((file, i) => (
                    <motion.div
                      key={file}
                      className="flex items-center gap-1 px-1.5 py-0.5 rounded bg-white/10"
                      initial={{ opacity: 0, x: -5 }}
                      animate={{ opacity: 1, x: 0 }}
                      transition={{ delay: 0.2 + i * 0.1 }}
                    >
                      <span className="text-[8px]">
                        {file.endsWith(".jpg") ? "📷" : "🎬"}
                      </span>
                      <span className="text-white/60 text-[8px] truncate">{file}</span>
                    </motion.div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </motion.div>

        {/* Transfer indicator */}
        <div className="flex flex-col items-center gap-3">
          <div className="relative h-12 flex items-center">
            <div className="w-16 md:w-20 h-0.5 bg-gradient-to-r from-blue-500/30 via-indigo-500/50 to-blue-500/30 rounded" />
            
            <AnimatePresence>
              {isPaired && (
                <>
                  {[0, 1, 2].map((i) => (
                    <motion.div
                      key={i}
                      className="absolute w-1.5 h-1.5 rounded-full bg-blue-400"
                      initial={{ left: 0, opacity: 0 }}
                      animate={{
                        left: isTransferring ? ["0%", "100%"] : "50%",
                        opacity: isTransferring ? [0, 1, 1, 0] : 0.6,
                      }}
                      transition={{
                        duration: 1.2,
                        repeat: isTransferring ? Infinity : 0,
                        delay: i * 0.25,
                        ease: "easeInOut",
                      }}
                    />
                  ))}
                </>
              )}
            </AnimatePresence>
          </div>

          <AnimatePresence mode="wait">
            {!isPaired ? (
              <motion.div
                key="unpaired"
                className="text-center"
                initial={{ opacity: 0, y: 5 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: -5 }}
              >
                <span className="text-xl">🔗</span>
                <p className="text-[var(--color-text-tertiary)] text-xs mt-1">Tap to pair</p>
              </motion.div>
            ) : isTransferring ? (
              <motion.div
                key="transferring"
                className="text-center"
                initial={{ opacity: 0, y: 5 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: -5 }}
              >
                <p className="text-[var(--color-accent)] text-sm font-medium">{progress}%</p>
              </motion.div>
            ) : progress >= 100 ? (
              <motion.div
                key="done"
                className="text-center"
                initial={{ opacity: 0, scale: 0.8 }}
                animate={{ opacity: 1, scale: 1 }}
              >
                <span className="text-xl">✅</span>
              </motion.div>
            ) : (
              <motion.div
                key="paired"
                className="text-center"
                initial={{ opacity: 0, y: 5 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: -5 }}
              >
                <span className="text-xl">✨</span>
                <p className="text-green-500 text-xs mt-1">Paired</p>
              </motion.div>
            )}
          </AnimatePresence>
        </div>

        {/* Mac */}
        <motion.div
          className="relative"
          animate={{ x: isPaired ? 0 : 10 }}
          transition={{ type: "spring", stiffness: 300, damping: 25 }}
        >
          <div className="relative w-28 md:w-36 h-20 md:h-24 bg-gradient-to-b from-gray-800 to-gray-900 rounded-t-lg p-0.5 shadow-xl">
            <div className="relative w-full h-full bg-gradient-to-br from-slate-800 to-slate-900 rounded-t overflow-hidden">
              <div className="absolute top-0 left-1/2 -translate-x-1/2 w-8 h-1.5 bg-black rounded-b" />
              <div className="flex items-center justify-center h-full">
                <div className="text-center">
                  <span className="text-xl md:text-2xl">💻</span>
                  <p className="text-white/80 text-[8px] mt-0.5 font-medium">Notchi</p>
                </div>
              </div>
              <AnimatePresence>
                {progress >= 100 && (
                  <motion.div
                    className="absolute bottom-1 right-1 w-3 h-3 rounded-full bg-green-500 flex items-center justify-center"
                    initial={{ scale: 0 }}
                    animate={{ scale: 1 }}
                    transition={{ type: "spring", stiffness: 500, damping: 25 }}
                  >
                    <span className="text-[6px] text-white">✓</span>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>
          <div className="w-full h-1.5 bg-gradient-to-b from-gray-700 to-gray-800 rounded-b" />
          <div className="w-14 h-0.5 mx-auto bg-gradient-to-b from-gray-800 to-gray-900 rounded-b" />
        </motion.div>
      </div>

      {/* Action button */}
      <div className="text-center mt-6">
        <motion.button
          className="btn-primary"
          onClick={handleTransfer}
          whileHover={{ scale: 1.02 }}
          whileTap={{ scale: 0.98 }}
          disabled={isTransferring}
        >
          {!isPaired ? "Pair Devices" : isTransferring ? "Transferring..." : "Send Files"}
        </motion.button>
      </div>

      {/* Features */}
      <div className="grid grid-cols-4 gap-2 mt-6 pt-6 border-t border-[var(--color-border)]">
        {[
          { icon: "📡", text: "Local Wi-Fi" },
          { icon: "🔐", text: "QR Pairing" },
          { icon: "🔄", text: "Dedup" },
          { icon: "📋", text: "Clipboard" },
        ].map(({ icon, text }) => (
          <div key={text} className="text-center">
            <span className="text-lg">{icon}</span>
            <p className="text-[var(--color-text-tertiary)] text-[10px] mt-0.5">{text}</p>
          </div>
        ))}
      </div>
    </div>
  );
}
