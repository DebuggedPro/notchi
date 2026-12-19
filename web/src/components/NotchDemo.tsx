"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { triggerMascotEvent } from "@/lib/mascotContext";
import { playNotchExpand, playNotchCollapse, playThemeSwitch, playClickPop } from "@/lib/sound";

type Theme = "dark" | "liquid-glass" | "light";

export default function NotchDemo() {
  const [isExpanded, setIsExpanded] = useState(false);
  const [theme, setTheme] = useState<Theme>("dark");
  const [progress] = useState(42);

  const themeStyles = {
    dark: {
      bg: "bg-black",
      text: "text-white",
      secondaryText: "text-white/60",
      border: "border-white/10",
    },
    "liquid-glass": {
      bg: "bg-white/20 backdrop-blur-2xl",
      text: "text-white",
      secondaryText: "text-white/70",
      border: "border-white/30",
    },
    light: {
      bg: "bg-white",
      text: "text-gray-900",
      secondaryText: "text-gray-500",
      border: "border-gray-200",
    },
  };

  const style = themeStyles[theme];

  const handleNotchClick = () => {
    const nextExpanded = !isExpanded;
    setIsExpanded(nextExpanded);
    
    if (nextExpanded) {
      playNotchExpand();
      triggerMascotEvent("wave");
    } else {
      playNotchCollapse();
    }
  };

  const handleThemeChange = (newTheme: Theme) => {
    setTheme(newTheme);
    playThemeSwitch();
    triggerMascotEvent("nod");
  };

  return (
    <div className="relative">
      {/* MacBook frame */}
      <div className="relative bg-gradient-to-b from-[#2D2D2D] to-[#1A1A1A] rounded-t-[20px] p-3 shadow-2xl">
        {/* Screen */}
        <div
          className={`relative ${
            theme === "light" ? "bg-gradient-to-br from-blue-100 to-purple-100" : "bg-gradient-to-br from-slate-900 to-slate-800"
          } rounded-t-[12px] overflow-hidden aspect-[16/10]`}
        >
          {/* Notch */}
          <div className="absolute top-0 left-1/2 -translate-x-1/2 z-20">
            <motion.div
              className={`${style.bg} cursor-pointer overflow-hidden`}
              style={{
                borderRadius: isExpanded ? "0 0 20px 20px" : "0 0 16px 16px",
              }}
              animate={{
                width: isExpanded ? 420 : 200,
                height: isExpanded ? 180 : 32,
              }}
              transition={{ type: "spring", stiffness: 400, damping: 35 }}
              onClick={handleNotchClick}
              whileHover={{ scale: isExpanded ? 1 : 1.02 }}
            >
              <AnimatePresence mode="wait">
                {!isExpanded ? (
                  <motion.div
                    key="collapsed"
                    className="flex items-center justify-between h-full px-4"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                  >
                    <div className="flex items-center gap-2">
                      <span className="text-xs">🎵</span>
                      <span className={`text-xs font-medium ${style.text}`}>
                        Safari
                      </span>
                    </div>
                    <div className="w-[6px] h-[6px] rounded-full bg-green-500" />
                    <span className={`text-xs ${style.secondaryText}`}>87%</span>
                  </motion.div>
                ) : (
                  <motion.div
                    key="expanded"
                    className="p-4 h-full"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                  >
                    {/* Media player card */}
                    <div className="flex gap-3">
                      {/* Album art */}
                      <div className="w-14 h-14 rounded-lg bg-gradient-to-br from-pink-500 via-purple-500 to-indigo-500 flex items-center justify-center flex-shrink-0">
                        <span className="text-2xl">🎵</span>
                      </div>

                      {/* Track info */}
                      <div className="flex-1 min-w-0">
                        <p className={`${style.text} font-semibold text-sm truncate`}>
                          Electric Feel
                        </p>
                        <p className={`${style.secondaryText} text-xs truncate`}>
                          MGMT • Oracular Spectacular
                        </p>

                        {/* Progress bar */}
                        <div className="mt-2.5">
                          <div className={`h-1 rounded-full ${theme === 'light' ? 'bg-gray-200' : 'bg-white/20'}`}>
                            <motion.div
                              className="h-full rounded-full bg-gradient-to-r from-pink-500 to-purple-500"
                              initial={{ width: 0 }}
                              animate={{ width: `${progress}%` }}
                              transition={{ duration: 0.5 }}
                            />
                          </div>
                          <div className={`flex justify-between text-[10px] mt-1 ${style.secondaryText}`}>
                            <span>1:47</span>
                            <span>4:20</span>
                          </div>
                        </div>
                      </div>
                    </div>

                    {/* Controls */}
                    <div className="flex items-center justify-center gap-6 mt-3">
                      <button 
                        className={`${style.secondaryText} hover:${style.text} transition-colors`}
                        onClick={(e) => { e.stopPropagation(); playClickPop(); }}
                      >
                        <svg className="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
                          <path d="M6 6h2v12H6zm3.5 6l8.5 6V6z" />
                        </svg>
                      </button>
                      <button 
                        className={`w-10 h-10 rounded-full ${theme === 'light' ? 'bg-gray-900 text-white' : 'bg-white text-gray-900'} flex items-center justify-center`}
                        onClick={(e) => { e.stopPropagation(); playClickPop(); }}
                      >
                        <svg className="w-5 h-5 ml-0.5" fill="currentColor" viewBox="0 0 24 24">
                          <path d="M8 5v14l11-7z" />
                        </svg>
                      </button>
                      <button 
                        className={`${style.secondaryText} hover:${style.text} transition-colors`}
                        onClick={(e) => { e.stopPropagation(); playClickPop(); }}
                      >
                        <svg className="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
                          <path d="M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z" />
                        </svg>
                      </button>
                    </div>

                    {/* Bottom widgets */}
                    <div className={`flex items-center justify-between mt-3 pt-3 ${style.border} border-t`}>
                      <div className="flex items-center gap-4">
                        <div className={`flex items-center gap-1.5 text-xs ${style.secondaryText}`}>
                          <span>🔋</span>
                          <span>87%</span>
                        </div>
                        <div className={`flex items-center gap-1.5 text-xs ${style.secondaryText}`}>
                          <span>🌤</span>
                          <span>22°</span>
                        </div>
                      </div>
                      <div className={`flex items-center gap-1.5 text-xs ${style.secondaryText}`}>
                        <span>⏱</span>
                        <span>+1m</span>
                        <span>+5m</span>
                      </div>
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>
            </motion.div>
          </div>

          {/* Fake desktop content */}
          <div className="absolute inset-0 flex items-center justify-center">
            <p className={`text-sm ${theme === "light" ? "text-gray-400" : "text-white/20"}`}>
              Click the notch to {isExpanded ? "collapse" : "expand"}
            </p>
          </div>
        </div>
      </div>

      {/* MacBook bottom bezel */}
      <div className="h-4 bg-gradient-to-b from-[#1A1A1A] to-[#0D0D0D] rounded-b-lg" />

      {/* Theme switcher */}
      <div className="flex justify-center gap-2 mt-6">
        {(["dark", "liquid-glass", "light"] as Theme[]).map((t) => (
          <button
            key={t}
            onClick={() => handleThemeChange(t)}
            className={`px-4 py-2 rounded-full text-sm font-medium transition-all ${
              theme === t
                ? "bg-[#1D1D1F] text-white"
                : "bg-[#F8F8FA] text-[#6E6E73] hover:bg-[#F0F0F2]"
            }`}
          >
            {t === "liquid-glass" ? "Liquid Glass" : t.charAt(0).toUpperCase() + t.slice(1)}
          </button>
        ))}
      </div>
    </div>
  );
}
