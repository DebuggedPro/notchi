"use client";

import { useState, useCallback } from "react";
import { motion, AnimatePresence } from "framer-motion";

type Theme = "liquid-glass" | "dark" | "light";

const springConfig = {
  type: "spring" as const,
  stiffness: 400,
  damping: 30,
};

export default function NotchDemo() {
  const [isExpanded, setIsExpanded] = useState(false);
  const [theme, setTheme] = useState<Theme>("dark");
  const [isPlaying, setIsPlaying] = useState(true);
  const [progress] = useState(42);

  const toggleExpand = useCallback(() => {
    setIsExpanded((prev) => !prev);
  }, []);

  const getThemeClasses = () => {
    switch (theme) {
      case "liquid-glass":
        return "bg-gradient-to-br from-white/20 via-white/10 to-white/5 border-white/30";
      case "dark":
        return "bg-black border-white/10";
      case "light":
        return "bg-gray-50 border-gray-200 text-gray-900";
    }
  };

  const getTextClasses = () => {
    return theme === "light" ? "text-gray-900" : "text-white";
  };

  const getSubTextClasses = () => {
    return theme === "light" ? "text-gray-500" : "text-white/60";
  };

  return (
    <div className="relative w-full max-w-3xl mx-auto">
      {/* MacBook Screen Frame */}
      <div className="device-frame">
        <div className="device-screen aspect-[16/10] relative">
          {/* Desktop wallpaper effect */}
          <div className="absolute inset-0">
            <div className="absolute top-1/4 left-1/4 w-64 h-64 bg-indigo-500/20 rounded-full blur-[80px]" />
            <div className="absolute bottom-1/4 right-1/4 w-64 h-64 bg-purple-500/20 rounded-full blur-[80px]" />
          </div>

          {/* Hardware notch cutout area */}
          <div className="absolute top-0 left-1/2 -translate-x-1/2 w-24 h-6 bg-black rounded-b-xl z-20">
            <div className="absolute top-2 left-1/2 -translate-x-1/2 w-2 h-2 bg-gray-800 rounded-full">
              <div className="absolute inset-0.5 bg-gray-700 rounded-full" />
            </div>
          </div>

          {/* Notchi Bar / Dashboard */}
          <motion.div
            className={`absolute top-0 left-1/2 -translate-x-1/2 z-30 cursor-pointer border backdrop-blur-xl ${getThemeClasses()}`}
            style={{
              boxShadow: "0 8px 32px rgba(0, 0, 0, 0.3)",
            }}
            initial={false}
            animate={{
              width: isExpanded ? 360 : 200,
              height: isExpanded ? 180 : 28,
              borderRadius: 16,
              y: 0,
            }}
            transition={springConfig}
            onClick={toggleExpand}
            onMouseEnter={() => !isExpanded && setIsExpanded(true)}
          >
            <AnimatePresence mode="wait">
              {!isExpanded ? (
                <motion.div
                  key="collapsed"
                  className={`flex items-center justify-between h-full px-3 ${getTextClasses()}`}
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  exit={{ opacity: 0 }}
                  transition={{ duration: 0.15 }}
                >
                  <div className="flex items-center gap-2">
                    <span className="text-xs font-medium opacity-70">Finder</span>
                  </div>
                  <div className="w-12" />
                  <div className="flex items-center gap-1.5">
                    <span className="text-xs font-medium">78%</span>
                    <div className="relative w-5 h-2.5 border border-current/40 rounded-sm">
                      <div
                        className="absolute left-0.5 top-0.5 bottom-0.5 bg-green-500 rounded-xs"
                        style={{ width: "78%" }}
                      />
                    </div>
                  </div>
                </motion.div>
              ) : (
                <motion.div
                  key="expanded"
                  className={`h-full p-4 ${getTextClasses()}`}
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  exit={{ opacity: 0 }}
                  transition={{ duration: 0.2, delay: 0.1 }}
                >
                  <div className="flex flex-col h-full">
                    <div className="flex items-start gap-3 flex-1">
                      <motion.div
                        className="w-14 h-14 rounded-lg bg-gradient-to-br from-pink-500 via-purple-500 to-indigo-500 flex-shrink-0 flex items-center justify-center"
                        layoutId="album-art"
                        transition={springConfig}
                      >
                        <span className="text-xl">🎵</span>
                      </motion.div>

                      <div className="flex-1 min-w-0">
                        <p className="text-sm font-semibold truncate">Electric Feel</p>
                        <p className={`text-xs truncate ${getSubTextClasses()}`}>MGMT</p>

                        <div className="mt-2 relative">
                          <div className={`h-1 rounded-full ${theme === "light" ? "bg-gray-200" : "bg-white/20"}`}>
                            <motion.div
                              className={`h-full rounded-full ${theme === "light" ? "bg-gray-900" : "bg-white"}`}
                              style={{ width: `${progress}%` }}
                            />
                          </div>
                          <div className="flex justify-between mt-1">
                            <span className={`text-[10px] ${getSubTextClasses()}`}>1:47</span>
                            <span className={`text-[10px] ${getSubTextClasses()}`}>4:19</span>
                          </div>
                        </div>

                        <div className="flex items-center gap-2 mt-1">
                          <button className="opacity-60 hover:opacity-100 transition-opacity">
                            <svg className="w-4 h-4" fill="currentColor" viewBox="0 0 20 20">
                              <path d="M8.445 14.832A1 1 0 0010 14v-8a1 1 0 00-1.555-.832l-5 3.5a1 1 0 000 1.664l5 3.5z" />
                            </svg>
                          </button>
                          <button
                            className={`w-7 h-7 rounded-full flex items-center justify-center transition-colors ${
                              theme === "light" ? "bg-gray-200 hover:bg-gray-300" : "bg-white/10 hover:bg-white/20"
                            }`}
                            onClick={(e) => {
                              e.stopPropagation();
                              setIsPlaying(!isPlaying);
                            }}
                          >
                            {isPlaying ? (
                              <svg className="w-3 h-3" fill="currentColor" viewBox="0 0 20 20">
                                <path fillRule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zM7 8a1 1 0 012 0v4a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v4a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                              </svg>
                            ) : (
                              <svg className="w-3 h-3" fill="currentColor" viewBox="0 0 20 20">
                                <path fillRule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM9.555 7.168A1 1 0 008 8v4a1 1 0 001.555.832l3-2a1 1 0 000-1.664l-3-2z" clipRule="evenodd" />
                              </svg>
                            )}
                          </button>
                          <button className="opacity-60 hover:opacity-100 transition-opacity">
                            <svg className="w-4 h-4" fill="currentColor" viewBox="0 0 20 20">
                              <path d="M11.555 5.168A1 1 0 0010 6v8a1 1 0 001.555.832l5-3.5a1 1 0 000-1.664l-5-3.5z" />
                            </svg>
                          </button>
                        </div>
                      </div>

                      <div className="flex items-end gap-0.5 h-10">
                        {[0.3, 0.6, 0.9, 0.5, 0.8, 0.4].map((h, i) => (
                          <motion.div
                            key={i}
                            className={`w-1 rounded-full ${theme === "light" ? "bg-purple-500" : "bg-purple-400"}`}
                            animate={{
                              height: isPlaying ? [h * 40, h * 16, h * 40] : h * 20,
                            }}
                            transition={{
                              duration: 0.6,
                              repeat: isPlaying ? Infinity : 0,
                              delay: i * 0.1,
                              ease: "easeInOut",
                            }}
                          />
                        ))}
                      </div>
                    </div>

                    <div className={`flex items-center justify-between mt-3 pt-3 border-t ${
                      theme === "light" ? "border-gray-200" : "border-white/10"
                    }`}>
                      <div className="flex gap-1">
                        {["+1m", "+5m", "+15m"].map((timer) => (
                          <button
                            key={timer}
                            className={`px-2 py-1 text-xs rounded-md transition-colors ${
                              theme === "light"
                                ? "bg-gray-100 hover:bg-gray-200 text-gray-700"
                                : "bg-white/10 hover:bg-white/20"
                            }`}
                            onClick={(e) => e.stopPropagation()}
                          >
                            {timer}
                          </button>
                        ))}
                      </div>

                      <div className="flex items-center gap-3">
                        <div className="flex items-center gap-1">
                          <span className="text-sm">☀️</span>
                          <span className="text-xs">72°</span>
                        </div>
                        <div className="flex items-center gap-1">
                          <span className="text-xs font-medium">78%</span>
                          <div className="relative w-4 h-2 border border-current/40 rounded-sm">
                            <div
                              className="absolute left-0.5 top-0.5 bottom-0.5 bg-green-500 rounded-xs"
                              style={{ width: "78%" }}
                            />
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </motion.div>

          <AnimatePresence>
            {isExpanded && (
              <motion.div
                className="absolute inset-0 z-10"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setIsExpanded(false)}
              />
            )}
          </AnimatePresence>
        </div>
      </div>

      {/* Mac stand */}
      <div className="relative">
        <div className="w-full h-2 bg-gradient-to-b from-gray-700 to-gray-800 rounded-b" />
        <div className="w-16 h-1 mx-auto bg-gradient-to-b from-gray-800 to-gray-900 rounded-b" />
      </div>

      {/* Theme switcher */}
      <div className="flex justify-center gap-2 mt-6">
        {(["dark", "liquid-glass", "light"] as Theme[]).map((t) => (
          <button
            key={t}
            onClick={() => setTheme(t)}
            className={`px-3 py-1.5 text-xs font-medium rounded-lg transition-all ${
              theme === t
                ? "bg-[var(--color-text-primary)] text-[var(--color-bg-primary)]"
                : "bg-[var(--color-bg-secondary)] text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)]"
            }`}
          >
            {t === "liquid-glass" ? "Liquid Glass" : t.charAt(0).toUpperCase() + t.slice(1)}
          </button>
        ))}
      </div>

      <p className="text-center text-sm text-[var(--color-text-tertiary)] mt-3">
        Hover or click the notch to expand
      </p>
    </div>
  );
}
