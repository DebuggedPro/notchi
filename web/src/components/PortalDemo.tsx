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
      }, 100);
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
    <div className="relative p-8 rounded-3xl bg-gradient-to-br from-indigo-500/10 via-purple-500/5 to-pink-500/10 border border-white/10 backdrop-blur-sm overflow-hidden">
      {/* Background effects */}
      <div className="absolute inset-0 opacity-30">
        <div className="absolute top-1/4 left-1/4 w-32 h-32 bg-indigo-500 rounded-full blur-[60px]" />
        <div className="absolute bottom-1/4 right-1/4 w-32 h-32 bg-purple-500 rounded-full blur-[60px]" />
      </div>

      <div className="relative flex items-center justify-center gap-8 md:gap-16">
        {/* iPhone */}
        <motion.div
          className="relative"
          animate={{ x: isPaired ? 0 : -20 }}
          transition={{ type: "spring", stiffness: 300, damping: 25 }}
        >
          <div className="relative w-24 md:w-32 h-48 md:h-64 bg-gradient-to-b from-gray-800 to-gray-900 rounded-[24px] p-1 shadow-2xl">
            <div className="absolute top-2 left-1/2 -translate-x-1/2 w-16 h-5 bg-black rounded-full z-10" />
            <div className="relative w-full h-full bg-gradient-to-br from-slate-900 to-slate-800 rounded-[20px] overflow-hidden">
              {/* iPhone content */}
              <div className="p-3 pt-8">
                <div className="text-center">
                  <span className="text-3xl md:text-4xl">📱</span>
                  <p className="text-white/80 text-xs mt-2 font-medium">Notchi Portal</p>
                  <p className="text-white/40 text-[10px]">iPhone</p>
                </div>

                {/* Files to send */}
                <div className="mt-4 space-y-1.5">
                  {["photo.jpg", "video.mp4", "doc.pdf"].map((file, i) => (
                    <motion.div
                      key={file}
                      className="flex items-center gap-1.5 px-2 py-1 rounded-md bg-white/10"
                      initial={{ opacity: 0, x: -10 }}
                      animate={{ opacity: 1, x: 0 }}
                      transition={{ delay: 0.2 + i * 0.1 }}
                    >
                      <span className="text-[10px]">
                        {file.endsWith(".jpg") ? "📷" : file.endsWith(".mp4") ? "🎬" : "📄"}
                      </span>
                      <span className="text-white/60 text-[10px] truncate">{file}</span>
                    </motion.div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </motion.div>

        {/* Transfer indicator */}
        <div className="flex flex-col items-center gap-4">
          {/* Connection line */}
          <div className="relative h-20 flex items-center">
            <div className="absolute w-24 md:w-32 h-0.5 bg-gradient-to-r from-indigo-500/50 via-purple-500/50 to-pink-500/50" />
            
            {/* Animated dots */}
            <AnimatePresence>
              {isPaired && (
                <>
                  {[0, 1, 2].map((i) => (
                    <motion.div
                      key={i}
                      className="absolute w-2 h-2 rounded-full bg-white"
                      initial={{ left: 0, opacity: 0 }}
                      animate={{
                        left: isTransferring ? ["0%", "100%"] : "50%",
                        opacity: isTransferring ? [0, 1, 1, 0] : 0.5,
                        scale: isTransferring ? [0.5, 1, 1, 0.5] : 1,
                      }}
                      transition={{
                        duration: 1.5,
                        repeat: isTransferring ? Infinity : 0,
                        delay: i * 0.3,
                        ease: "easeInOut",
                      }}
                    />
                  ))}
                </>
              )}
            </AnimatePresence>
          </div>

          {/* Status */}
          <div className="text-center">
            <AnimatePresence mode="wait">
              {!isPaired ? (
                <motion.div
                  key="unpaired"
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -10 }}
                >
                  <span className="text-2xl">🔗</span>
                  <p className="text-white/60 text-xs mt-1">Tap to pair</p>
                </motion.div>
              ) : isTransferring ? (
                <motion.div
                  key="transferring"
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -10 }}
                >
                  <span className="text-2xl">📤</span>
                  <p className="text-white text-xs mt-1 font-medium">{progress}%</p>
                  <p className="text-white/40 text-[10px]">Sending...</p>
                </motion.div>
              ) : progress >= 100 ? (
                <motion.div
                  key="done"
                  initial={{ opacity: 0, scale: 0.8 }}
                  animate={{ opacity: 1, scale: 1 }}
                >
                  <span className="text-2xl">✅</span>
                  <p className="text-green-400 text-xs mt-1">Complete!</p>
                </motion.div>
              ) : (
                <motion.div
                  key="paired"
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -10 }}
                >
                  <span className="text-2xl">✨</span>
                  <p className="text-green-400/80 text-xs mt-1">Paired</p>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>

        {/* Mac */}
        <motion.div
          className="relative"
          animate={{ x: isPaired ? 0 : 20 }}
          transition={{ type: "spring", stiffness: 300, damping: 25 }}
        >
          <div className="relative w-32 md:w-44 h-24 md:h-28 bg-gradient-to-b from-gray-800 to-gray-900 rounded-t-lg p-0.5 shadow-2xl">
            <div className="relative w-full h-full bg-gradient-to-br from-slate-900 to-slate-800 rounded-t-md overflow-hidden">
              {/* Screen notch */}
              <div className="absolute top-0 left-1/2 -translate-x-1/2 w-10 h-2 bg-black rounded-b-lg" />
              
              {/* Mac content */}
              <div className="flex items-center justify-center h-full">
                <div className="text-center">
                  <span className="text-2xl md:text-3xl">💻</span>
                  <p className="text-white/80 text-[10px] mt-1 font-medium">Notchi</p>
                  <p className="text-white/40 text-[8px]">Mac</p>
                </div>
              </div>

              {/* Received files indicator */}
              <AnimatePresence>
                {progress >= 100 && (
                  <motion.div
                    className="absolute bottom-1 right-1 w-4 h-4 rounded-full bg-green-500 flex items-center justify-center"
                    initial={{ scale: 0 }}
                    animate={{ scale: 1 }}
                    transition={{ type: "spring", stiffness: 500, damping: 25 }}
                  >
                    <span className="text-[8px]">✓</span>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>
          {/* Mac stand */}
          <div className="w-full h-2 bg-gradient-to-b from-gray-700 to-gray-800 rounded-b" />
          <div className="w-16 md:w-20 h-1 mx-auto bg-gradient-to-b from-gray-800 to-gray-900 rounded-b" />
        </motion.div>
      </div>

      {/* Action button */}
      <div className="relative text-center mt-6">
        <motion.button
          className="px-6 py-2.5 rounded-full bg-gradient-to-r from-indigo-500 to-purple-500 text-white font-medium text-sm hover:from-indigo-600 hover:to-purple-600 transition-all shadow-lg shadow-indigo-500/25"
          onClick={handleTransfer}
          whileHover={{ scale: 1.05 }}
          whileTap={{ scale: 0.95 }}
          disabled={isTransferring}
        >
          {!isPaired ? "Pair Devices" : isTransferring ? "Transferring..." : "Send Files"}
        </motion.button>

        <p className="text-white/40 text-xs mt-3">
          Direct Wi-Fi transfer via Bonjour • No cloud upload
        </p>
      </div>

      {/* Features */}
      <div className="relative grid grid-cols-2 md:grid-cols-4 gap-3 mt-6 pt-6 border-t border-white/10">
        {[
          { icon: "📡", text: "Local Network" },
          { icon: "🔐", text: "QR Pairing" },
          { icon: "🔄", text: "SHA-256 Dedup" },
          { icon: "📋", text: "Clipboard Sync" },
        ].map(({ icon, text }) => (
          <div key={text} className="text-center">
            <span className="text-lg">{icon}</span>
            <p className="text-white/60 text-[10px] mt-1">{text}</p>
          </div>
        ))}
      </div>
    </div>
  );
}
