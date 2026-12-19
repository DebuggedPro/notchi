"use client";

import { useState } from "react";
import { motion } from "framer-motion";

const frequencies = ["60Hz", "230Hz", "910Hz", "4kHz", "14kHz"];
const defaultLevels = [0.6, 0.8, 0.5, 0.7, 0.4];

export default function EQVisualization() {
  const [levels, setLevels] = useState(defaultLevels);
  const [isDragging, setIsDragging] = useState<number | null>(null);

  const handleDrag = (index: number, e: React.MouseEvent<HTMLDivElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const y = e.clientY - rect.top;
    const height = rect.height;
    const newLevel = Math.max(0, Math.min(1, 1 - y / height));
    
    setLevels((prev) => {
      const newLevels = [...prev];
      newLevels[index] = newLevel;
      return newLevels;
    });
  };

  return (
    <div className="relative p-6 rounded-2xl bg-gradient-to-br from-purple-500/10 to-indigo-500/10 border border-white/10 backdrop-blur-sm">
      <div className="flex items-center justify-between mb-4">
        <h4 className="text-white font-medium">5-Band Equalizer</h4>
        <span className="text-white/40 text-xs">Per-app curves</span>
      </div>

      {/* EQ Grid */}
      <div className="relative h-32 flex items-end justify-between gap-2">
        {/* Grid lines */}
        <div className="absolute inset-0 flex flex-col justify-between pointer-events-none">
          {[0, 1, 2, 3, 4].map((i) => (
            <div
              key={i}
              className="w-full h-px bg-white/10"
            />
          ))}
        </div>

        {/* Bars */}
        {levels.map((level, index) => (
          <div
            key={index}
            className="relative flex-1 h-full cursor-ns-resize"
            onMouseDown={() => setIsDragging(index)}
            onMouseMove={(e) => isDragging === index && handleDrag(index, e)}
            onMouseUp={() => setIsDragging(null)}
            onMouseLeave={() => setIsDragging(null)}
          >
            <motion.div
              className="absolute bottom-0 left-1/2 -translate-x-1/2 w-6 rounded-t-lg bg-gradient-to-t from-purple-500 to-indigo-400"
              style={{ height: `${level * 100}%` }}
              animate={{ height: `${level * 100}%` }}
              transition={{ type: "spring", stiffness: 400, damping: 30 }}
            >
              {/* Glow effect */}
              <div className="absolute inset-0 rounded-t-lg bg-gradient-to-t from-purple-500/50 to-transparent blur-sm" />
              
              {/* Handle */}
              <motion.div
                className="absolute -top-1.5 left-1/2 -translate-x-1/2 w-4 h-3 rounded-full bg-white shadow-lg"
                whileHover={{ scale: 1.2 }}
                whileTap={{ scale: 0.9 }}
              />
            </motion.div>

            {/* Frequency label */}
            <span className="absolute -bottom-5 left-1/2 -translate-x-1/2 text-[10px] text-white/40 whitespace-nowrap">
              {frequencies[index]}
            </span>
          </div>
        ))}
      </div>

      {/* dB scale */}
      <div className="absolute left-1 top-6 bottom-14 flex flex-col justify-between text-[10px] text-white/30">
        <span>+12</span>
        <span>0</span>
        <span>-12</span>
      </div>

      {/* Preset selector */}
      <div className="flex gap-2 mt-8">
        {["Flat", "Bass Boost", "Vocal", "Electronic"].map((preset) => (
          <button
            key={preset}
            className="px-2 py-1 text-xs rounded-md bg-white/5 hover:bg-white/10 text-white/60 hover:text-white transition-colors"
            onClick={() => {
              switch (preset) {
                case "Flat":
                  setLevels([0.5, 0.5, 0.5, 0.5, 0.5]);
                  break;
                case "Bass Boost":
                  setLevels([0.9, 0.7, 0.4, 0.3, 0.3]);
                  break;
                case "Vocal":
                  setLevels([0.4, 0.5, 0.8, 0.7, 0.4]);
                  break;
                case "Electronic":
                  setLevels([0.8, 0.6, 0.4, 0.7, 0.9]);
                  break;
              }
            }}
          >
            {preset}
          </button>
        ))}
      </div>
    </div>
  );
}
