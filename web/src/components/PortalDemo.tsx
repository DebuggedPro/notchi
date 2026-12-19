"use client";

import { useState, useEffect } from "react";
import { motion, AnimatePresence } from "framer-motion";

export default function PortalDemo() {
  const [transferState, setTransferState] = useState<"idle" | "connecting" | "transferring" | "done">("idle");
  const [progress, setProgress] = useState(0);

  useEffect(() => {
    if (transferState === "connecting") {
      const timer = setTimeout(() => setTransferState("transferring"), 1500);
      return () => clearTimeout(timer);
    }
    if (transferState === "transferring") {
      const interval = setInterval(() => {
        setProgress((p) => {
          if (p >= 100) {
            clearInterval(interval);
            setTransferState("done");
            return 100;
          }
          return p + 5;
        });
      }, 100);
      return () => clearInterval(interval);
    }
    if (transferState === "done") {
      const timer = setTimeout(() => {
        setTransferState("idle");
        setProgress(0);
      }, 2000);
      return () => clearTimeout(timer);
    }
  }, [transferState]);

  const startTransfer = () => {
    if (transferState === "idle") {
      setTransferState("connecting");
      setProgress(0);
    }
  };

  return (
    <div className="relative">
      <div className="flex items-center justify-center gap-8">
        {/* iPhone */}
        <motion.div
          className="relative"
          animate={{
            x: transferState === "transferring" ? -5 : 0,
          }}
          transition={{ type: "spring", stiffness: 300 }}
        >
          <div className="w-24 h-48 bg-[#1D1D1F] rounded-[24px] p-1.5 shadow-xl">
            <div className="w-full h-full bg-gradient-to-b from-blue-400 to-purple-500 rounded-[20px] flex flex-col items-center justify-center">
              {/* Dynamic Island */}
              <div className="absolute top-3 w-16 h-5 bg-black rounded-full" />
              
              {/* Content */}
              <div className="text-white text-center mt-6">
                <span className="text-3xl">📸</span>
                <p className="text-xs mt-2 opacity-80">
                  {transferState === "idle" && "Tap to send"}
                  {transferState === "connecting" && "Connecting..."}
                  {transferState === "transferring" && "Sending..."}
                  {transferState === "done" && "Sent!"}
                </p>
              </div>
            </div>
          </div>
        </motion.div>

        {/* Transfer animation */}
        <div className="relative w-20 h-20">
          <AnimatePresence>
            {transferState === "transferring" && (
              <motion.div
                className="absolute inset-0 flex items-center justify-center"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
              >
                {[0, 1, 2].map((i) => (
                  <motion.div
                    key={i}
                    className="absolute w-3 h-3 bg-blue-500 rounded-full"
                    animate={{
                      x: [0, 60, 60],
                      opacity: [1, 1, 0],
                    }}
                    transition={{
                      duration: 1,
                      delay: i * 0.2,
                      repeat: Infinity,
                      ease: "easeInOut",
                    }}
                  />
                ))}
              </motion.div>
            )}
          </AnimatePresence>

          {/* Arrow */}
          <div className="absolute inset-0 flex items-center justify-center">
            <svg
              className={`w-8 h-8 transition-colors ${
                transferState === "idle" ? "text-gray-300" : "text-blue-500"
              }`}
              fill="none"
              stroke="currentColor"
              viewBox="0 0 24 24"
            >
              <path
                strokeLinecap="round"
                strokeLinejoin="round"
                strokeWidth={2}
                d="M13 7l5 5m0 0l-5 5m5-5H6"
              />
            </svg>
          </div>
        </div>

        {/* MacBook */}
        <motion.div
          className="relative"
          animate={{
            x: transferState === "transferring" ? 5 : 0,
          }}
          transition={{ type: "spring", stiffness: 300 }}
        >
          <div className="w-40 h-28 bg-[#2D2D2D] rounded-t-lg p-1 shadow-xl">
            <div className="w-full h-full bg-gradient-to-br from-slate-800 to-slate-900 rounded-t-md flex items-center justify-center">
              {/* Notch indicator */}
              <div className="absolute top-1 w-12 h-3 bg-black rounded-b-lg flex items-center justify-center">
                {transferState === "transferring" && (
                  <motion.div
                    className="w-2 h-2 bg-blue-500 rounded-full"
                    animate={{ scale: [1, 1.2, 1] }}
                    transition={{ duration: 0.5, repeat: Infinity }}
                  />
                )}
              </div>
              
              {/* Content */}
              <div className="text-white text-center">
                {transferState === "done" ? (
                  <motion.div
                    initial={{ scale: 0 }}
                    animate={{ scale: 1 }}
                    className="text-3xl"
                  >
                    ✅
                  </motion.div>
                ) : (
                  <span className="text-2xl opacity-50">🖥️</span>
                )}
              </div>
            </div>
          </div>
          <div className="w-48 h-2 bg-[#1A1A1A] rounded-b-lg -ml-4" />
        </motion.div>
      </div>

      {/* Progress bar */}
      {transferState === "transferring" && (
        <motion.div
          className="mt-6 max-w-xs mx-auto"
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
        >
          <div className="h-2 bg-gray-200 rounded-full overflow-hidden">
            <motion.div
              className="h-full bg-gradient-to-r from-blue-500 to-purple-500"
              style={{ width: `${progress}%` }}
            />
          </div>
          <p className="text-center text-sm text-[#86868B] mt-2">
            Transferring photo... {progress}%
          </p>
        </motion.div>
      )}

      {/* Start button */}
      {transferState === "idle" && (
        <div className="text-center mt-6">
          <button
            onClick={startTransfer}
            className="btn-blue"
          >
            Start demo transfer
          </button>
        </div>
      )}

      {/* Success message */}
      <AnimatePresence>
        {transferState === "done" && (
          <motion.p
            className="text-center text-sm text-[#10B981] mt-6 font-medium"
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0 }}
          >
            ✓ Photo transferred to Downloads
          </motion.p>
        )}
      </AnimatePresence>
    </div>
  );
}
