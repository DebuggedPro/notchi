"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";

type Corner = "top-left" | "top-right" | "bottom-left" | "bottom-right";

interface CornerAction {
  corner: Corner;
  action: string;
  shortcut?: string;
  icon: string;
}

const cornerActions: CornerAction[] = [
  {
    corner: "top-left",
    action: "Close Current Tab",
    shortcut: "⌘W",
    icon: "⌧",
  },
  {
    corner: "top-right",
    action: "Close Front Window",
    icon: "✕",
  },
  {
    corner: "bottom-left",
    action: "Quit Front App",
    shortcut: "Graceful",
    icon: "⏻",
  },
  {
    corner: "bottom-right",
    action: "Dismiss Dialog",
    icon: "↩",
  },
];

const springConfig = {
  type: "spring" as const,
  stiffness: 400,
  damping: 25,
};

export default function CornerGesturesDemo() {
  const [activeCorner, setActiveCorner] = useState<Corner | null>(null);
  const [showFeedback, setShowFeedback] = useState(false);

  const handleCornerClick = (corner: Corner) => {
    setActiveCorner(corner);
    setShowFeedback(true);
    setTimeout(() => setShowFeedback(false), 1500);
  };

  const getCornerPosition = (corner: Corner) => {
    switch (corner) {
      case "top-left": return "top-0 left-0";
      case "top-right": return "top-0 right-0";
      case "bottom-left": return "bottom-0 left-0";
      case "bottom-right": return "bottom-0 right-0";
    }
  };

  const getCornerRadius = (corner: Corner) => {
    switch (corner) {
      case "top-left": return "rounded-br-xl";
      case "top-right": return "rounded-bl-xl";
      case "bottom-left": return "rounded-tr-xl";
      case "bottom-right": return "rounded-tl-xl";
    }
  };

  const activeAction = cornerActions.find((a) => a.corner === activeCorner);

  return (
    <div className="relative w-full max-w-2xl mx-auto">
      {/* Mac Screen Frame */}
      <div className="device-frame">
        <div className="device-screen aspect-[16/10] relative">
          {/* Desktop background */}
          <div className="absolute inset-0 opacity-50">
            <div className="absolute top-1/3 left-1/4 w-48 h-48 bg-indigo-500/30 rounded-full blur-[60px]" />
            <div className="absolute bottom-1/3 right-1/4 w-48 h-48 bg-purple-500/30 rounded-full blur-[60px]" />
          </div>

          {/* Menu bar */}
          <div className="absolute top-0 left-0 right-0 h-6 bg-black/40 backdrop-blur-md flex items-center px-3">
            <span className="text-white/80 text-xs font-medium"> Finder</span>
            <div className="flex items-center gap-3 ml-3">
              {["File", "Edit", "View", "Go"].map((item) => (
                <span key={item} className="text-white/50 text-xs">{item}</span>
              ))}
            </div>
          </div>

          {/* Corner zones */}
          {cornerActions.map(({ corner, action, shortcut, icon }) => (
            <motion.div
              key={corner}
              className={`absolute ${getCornerPosition(corner)} w-16 h-16 cursor-pointer z-10`}
              onMouseEnter={() => setActiveCorner(corner)}
              onMouseLeave={() => !showFeedback && setActiveCorner(null)}
              onClick={() => handleCornerClick(corner)}
            >
              <motion.div
                className={`absolute ${getCornerPosition(corner)} w-10 h-10 ${getCornerRadius(corner)} bg-gradient-to-br from-blue-500 to-indigo-600 flex items-center justify-center`}
                initial={{ opacity: 0.4, scale: 0.85 }}
                animate={{
                  opacity: activeCorner === corner ? 1 : 0.4,
                  scale: activeCorner === corner ? 1 : 0.85,
                }}
                whileHover={{ scale: 1.1 }}
                transition={springConfig}
              >
                <span className="text-white text-sm font-bold">{icon}</span>
              </motion.div>

              <AnimatePresence>
                {activeCorner === corner && (
                  <motion.div
                    className={`absolute ${
                      corner.includes("left") ? "left-12" : "right-12"
                    } ${
                      corner.includes("top") ? "top-1" : "bottom-1"
                    } bg-black/90 backdrop-blur-md rounded-lg px-3 py-2 whitespace-nowrap z-20`}
                    initial={{ opacity: 0, scale: 0.9 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0, scale: 0.9 }}
                    transition={springConfig}
                  >
                    <p className="text-white text-sm font-medium">{action}</p>
                    {shortcut && (
                      <p className="text-white/60 text-xs mt-0.5">{shortcut}</p>
                    )}
                  </motion.div>
                )}
              </AnimatePresence>
            </motion.div>
          ))}

          {/* Center content */}
          <div className="absolute inset-0 flex items-center justify-center">
            <AnimatePresence mode="wait">
              {activeAction ? (
                <motion.div
                  key={activeAction.corner}
                  className="text-center"
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -10 }}
                  transition={springConfig}
                >
                  <div className="inline-flex items-center gap-3 px-5 py-3 rounded-xl bg-gradient-to-r from-blue-500 to-indigo-600">
                    <span className="text-white text-xl">{activeAction.icon}</span>
                    <div className="text-left">
                      <p className="text-white font-semibold">{activeAction.action}</p>
                      {activeAction.shortcut && (
                        <p className="text-white/80 text-sm">{activeAction.shortcut}</p>
                      )}
                    </div>
                  </div>
                </motion.div>
              ) : (
                <motion.div
                  key="default"
                  className="text-center"
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  exit={{ opacity: 0 }}
                >
                  <p className="text-white/60 text-sm">Hover or click any corner</p>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* Notch feedback HUD */}
          <AnimatePresence>
            {showFeedback && activeAction && (
              <motion.div
                className="absolute top-0 left-1/2 -translate-x-1/2 z-30"
                initial={{ opacity: 0, y: -20 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: -10 }}
                transition={springConfig}
              >
                <div className="bg-black/95 backdrop-blur-xl rounded-b-2xl px-5 py-2.5 border border-white/10">
                  <div className="flex items-center gap-2">
                    <span className="text-white">{activeAction.icon}</span>
                    <p className="text-white font-medium text-sm">{activeAction.action}</p>
                  </div>
                </div>
              </motion.div>
            )}
          </AnimatePresence>
        </div>
      </div>

      {/* Trigger methods */}
      <div className="flex flex-wrap justify-center gap-3 mt-6">
        {[
          { icon: "👆", text: "Two-finger swipe" },
          { icon: "🖱️", text: "Middle-click" },
          { icon: "⌥", text: "Option + Click" },
        ].map(({ icon, text }) => (
          <div
            key={text}
            className="flex items-center gap-2 px-3 py-2 rounded-lg bg-[var(--color-bg-secondary)] border border-[var(--color-border)]"
          >
            <span className="text-sm">{icon}</span>
            <span className="text-[var(--color-text-secondary)] text-sm">{text}</span>
          </div>
        ))}
      </div>
    </div>
  );
}
