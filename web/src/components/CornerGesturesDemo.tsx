"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";

type Corner = "top-left" | "top-right" | "bottom-left" | "bottom-right";

interface CornerAction {
  corner: Corner;
  action: string;
  shortcut?: string;
  icon: string;
  color: string;
}

const cornerActions: CornerAction[] = [
  {
    corner: "top-left",
    action: "Close Current Tab",
    shortcut: "⌘W",
    icon: "⌧",
    color: "from-blue-500 to-cyan-500",
  },
  {
    corner: "top-right",
    action: "Close Front Window",
    shortcut: "",
    icon: "✕",
    color: "from-orange-500 to-amber-500",
  },
  {
    corner: "bottom-left",
    action: "Quit Front App",
    shortcut: "Graceful",
    icon: "⏻",
    color: "from-red-500 to-pink-500",
  },
  {
    corner: "bottom-right",
    action: "Dismiss Dialog",
    shortcut: "",
    icon: "↩",
    color: "from-purple-500 to-violet-500",
  },
];

const springConfig = {
  type: "spring" as const,
  stiffness: 500,
  damping: 30,
};

export default function CornerGesturesDemo() {
  const [activeCorner, setActiveCorner] = useState<Corner | null>(null);
  const [showFeedback, setShowFeedback] = useState(false);

  const handleCornerHover = (corner: Corner) => {
    setActiveCorner(corner);
  };

  const handleCornerClick = (corner: Corner) => {
    setActiveCorner(corner);
    setShowFeedback(true);
    setTimeout(() => setShowFeedback(false), 1500);
  };

  const getCornerPosition = (corner: Corner) => {
    switch (corner) {
      case "top-left":
        return "top-0 left-0";
      case "top-right":
        return "top-0 right-0";
      case "bottom-left":
        return "bottom-0 left-0";
      case "bottom-right":
        return "bottom-0 right-0";
    }
  };

  const getCornerRadius = (corner: Corner) => {
    switch (corner) {
      case "top-left":
        return "rounded-br-2xl";
      case "top-right":
        return "rounded-bl-2xl";
      case "bottom-left":
        return "rounded-tr-2xl";
      case "bottom-right":
        return "rounded-tl-2xl";
    }
  };

  const activeAction = cornerActions.find((a) => a.corner === activeCorner);

  return (
    <div className="relative w-full max-w-3xl mx-auto">
      {/* Mac Screen Frame */}
      <div className="relative bg-gradient-to-b from-gray-800 to-gray-900 rounded-2xl p-1.5 shadow-2xl">
        <div className="relative bg-gradient-to-br from-slate-900 via-slate-800 to-slate-900 rounded-xl aspect-[16/10] overflow-hidden">
          {/* Desktop background */}
          <div className="absolute inset-0 opacity-30">
            <div className="absolute top-1/3 left-1/4 w-64 h-64 bg-indigo-500 rounded-full blur-[80px]" />
            <div className="absolute bottom-1/3 right-1/4 w-64 h-64 bg-purple-500 rounded-full blur-[80px]" />
          </div>

          {/* Menu bar */}
          <div className="absolute top-0 left-0 right-0 h-7 bg-black/50 backdrop-blur-md flex items-center px-3">
            <span className="text-white/80 text-xs font-semibold">  Finder</span>
            <div className="flex items-center gap-4 ml-4">
              {["File", "Edit", "View", "Go", "Window", "Help"].map((item) => (
                <span key={item} className="text-white/60 text-xs">
                  {item}
                </span>
              ))}
            </div>
          </div>

          {/* Corner zones */}
          {cornerActions.map(({ corner, action, shortcut, icon, color }) => (
            <motion.div
              key={corner}
              className={`absolute ${getCornerPosition(corner)} w-20 h-20 cursor-pointer z-10`}
              onMouseEnter={() => handleCornerHover(corner)}
              onMouseLeave={() => setActiveCorner(null)}
              onClick={() => handleCornerClick(corner)}
            >
              {/* Corner indicator */}
              <motion.div
                className={`absolute ${getCornerPosition(corner)} w-12 h-12 ${getCornerRadius(corner)} bg-gradient-to-br ${color} flex items-center justify-center`}
                initial={{ opacity: 0.3, scale: 0.8 }}
                animate={{
                  opacity: activeCorner === corner ? 1 : 0.4,
                  scale: activeCorner === corner ? 1 : 0.85,
                }}
                whileHover={{ scale: 1.1 }}
                transition={springConfig}
              >
                <span className="text-white text-lg font-bold">{icon}</span>
              </motion.div>

              {/* Tooltip */}
              <AnimatePresence>
                {activeCorner === corner && (
                  <motion.div
                    className={`absolute ${
                      corner.includes("left") ? "left-14" : "right-14"
                    } ${
                      corner.includes("top") ? "top-2" : "bottom-2"
                    } bg-black/80 backdrop-blur-md rounded-lg px-3 py-2 whitespace-nowrap z-20`}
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

          {/* Center content - Feature description */}
          <div className="absolute inset-0 flex items-center justify-center">
            <div className="text-center">
              <motion.div
                className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white/5 backdrop-blur-sm border border-white/10 mb-4"
                animate={{
                  borderColor: activeCorner
                    ? "rgba(255,255,255,0.3)"
                    : "rgba(255,255,255,0.1)",
                }}
              >
                <span className="text-white/60 text-sm">
                  Hover or click any corner
                </span>
              </motion.div>

              <AnimatePresence mode="wait">
                {activeAction ? (
                  <motion.div
                    key={activeAction.corner}
                    initial={{ opacity: 0, y: 10 }}
                    animate={{ opacity: 1, y: 0 }}
                    exit={{ opacity: 0, y: -10 }}
                    transition={springConfig}
                  >
                    <div
                      className={`inline-flex items-center gap-3 px-6 py-3 rounded-2xl bg-gradient-to-r ${activeAction.color}`}
                    >
                      <span className="text-white text-2xl">
                        {activeAction.icon}
                      </span>
                      <div className="text-left">
                        <p className="text-white font-semibold">
                          {activeAction.action}
                        </p>
                        {activeAction.shortcut && (
                          <p className="text-white/80 text-sm">
                            {activeAction.shortcut}
                          </p>
                        )}
                      </div>
                    </div>
                  </motion.div>
                ) : (
                  <motion.p
                    key="default"
                    className="text-white/40 text-sm"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                  >
                    Corner gestures for instant actions
                  </motion.p>
                )}
              </AnimatePresence>
            </div>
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
                <div className="bg-black/90 backdrop-blur-xl rounded-b-2xl px-6 py-3 border border-white/10">
                  <div className="flex items-center gap-3">
                    <div
                      className={`w-8 h-8 rounded-lg bg-gradient-to-br ${activeAction.color} flex items-center justify-center`}
                    >
                      <span className="text-white">{activeAction.icon}</span>
                    </div>
                    <div>
                      <p className="text-white font-medium text-sm">
                        {activeAction.action}
                      </p>
                      <p className="text-white/60 text-xs">Triggered</p>
                    </div>
                  </div>
                </div>
              </motion.div>
            )}
          </AnimatePresence>
        </div>
      </div>

      {/* Trigger methods info */}
      <div className="flex flex-wrap justify-center gap-4 mt-6">
        {[
          { icon: "👆", text: "Two-finger swipe" },
          { icon: "🖱️", text: "Middle-click" },
          { icon: "⌥", text: "Option + Click" },
        ].map(({ icon, text }) => (
          <div
            key={text}
            className="flex items-center gap-2 px-3 py-1.5 rounded-full bg-white/5 border border-white/10"
          >
            <span>{icon}</span>
            <span className="text-white/60 text-sm">{text}</span>
          </div>
        ))}
      </div>
    </div>
  );
}
