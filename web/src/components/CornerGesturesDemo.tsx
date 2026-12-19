"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { triggerMascotEvent } from "@/lib/mascotContext";
import { playClickPop, playHoverTick } from "@/lib/sound";

const corners = [
  { id: "tl", label: "Close Tab", shortcut: "⌘W", position: "top-0 left-0", hoverPosition: "top-2 left-2" },
  { id: "tr", label: "Close Window", shortcut: "", position: "top-0 right-0", hoverPosition: "top-2 right-2" },
  { id: "bl", label: "Quit App", shortcut: "Graceful", position: "bottom-0 left-0", hoverPosition: "bottom-2 left-2" },
  { id: "br", label: "Dismiss", shortcut: "Dialog", position: "bottom-0 right-0", hoverPosition: "bottom-2 right-2" },
];

export default function CornerGesturesDemo() {
  const [activeCorner, setActiveCorner] = useState<string | null>(null);
  const [triggered, setTriggered] = useState<string | null>(null);

  const handleTrigger = (cornerId: string) => {
    playClickPop();
    setTriggered(cornerId);
    triggerMascotEvent("spin");
    setTimeout(() => setTriggered(null), 1000);
  };

  const handleCornerHover = (cornerId: string | null) => {
    if (cornerId && !activeCorner) {
      playHoverTick();
    }
    setActiveCorner(cornerId);
  };

  return (
    <div className="relative">
      {/* Demo screen */}
      <div className="relative bg-gradient-to-br from-slate-800 to-slate-900 rounded-2xl aspect-[4/3] overflow-hidden shadow-2xl">
        {/* Fake window */}
        <div className="absolute inset-6 bg-white rounded-xl shadow-lg overflow-hidden">
          {/* Title bar */}
          <div className="flex items-center gap-2 px-4 py-3 bg-gray-100 border-b border-gray-200">
            <div className="flex gap-1.5">
              <div className="w-3 h-3 rounded-full bg-red-500" />
              <div className="w-3 h-3 rounded-full bg-yellow-500" />
              <div className="w-3 h-3 rounded-full bg-green-500" />
            </div>
            <span className="text-xs text-gray-500 ml-2">Safari — github.com</span>
          </div>
          {/* Content */}
          <div className="p-6 text-center">
            <p className="text-gray-400 text-sm">Move to a corner and click</p>
          </div>
        </div>

        {/* Corner zones */}
        {corners.map((corner) => (
          <div
            key={corner.id}
            className={`absolute ${corner.position} w-20 h-20 cursor-pointer`}
            onMouseEnter={() => handleCornerHover(corner.id)}
            onMouseLeave={() => handleCornerHover(null)}
            onClick={() => handleTrigger(corner.id)}
          >
            <motion.div
              className={`absolute ${corner.hoverPosition} w-16 h-16 rounded-xl border-2 border-dashed transition-colors ${
                activeCorner === corner.id
                  ? "border-blue-400 bg-blue-400/10"
                  : "border-white/20"
              }`}
              animate={{
                scale: activeCorner === corner.id ? 1.1 : 1,
              }}
              transition={{ type: "spring", stiffness: 400, damping: 25 }}
            />
          </div>
        ))}

        {/* Triggered feedback */}
        <AnimatePresence>
          {triggered && (
            <motion.div
              className="absolute inset-x-0 top-1/2 -translate-y-1/2 flex justify-center"
              initial={{ opacity: 0, scale: 0.8 }}
              animate={{ opacity: 1, scale: 1 }}
              exit={{ opacity: 0, scale: 0.8 }}
            >
              <div className="bg-black/80 backdrop-blur-xl text-white px-6 py-3 rounded-2xl">
                <p className="font-medium">
                  {corners.find((c) => c.id === triggered)?.label}
                </p>
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Active corner tooltip */}
        <AnimatePresence>
          {activeCorner && !triggered && (
            <motion.div
              className="absolute left-1/2 -translate-x-1/2 bottom-6"
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: 10 }}
            >
              <div className="bg-white shadow-lg rounded-xl px-4 py-3 text-center">
                <p className="text-sm font-medium text-gray-900">
                  {corners.find((c) => c.id === activeCorner)?.label}
                </p>
                <p className="text-xs text-gray-500 mt-0.5">
                  {corners.find((c) => c.id === activeCorner)?.shortcut || "Click to trigger"}
                </p>
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </div>

      {/* Corner legend */}
      <div className="grid grid-cols-2 gap-3 mt-6">
        {corners.map((corner) => (
          <div
            key={corner.id}
            className={`bg-[#F8F8FA] rounded-xl p-3 text-center transition-colors ${
              activeCorner === corner.id ? "bg-blue-50" : ""
            }`}
          >
            <p className="text-xs text-[#86868B]">
              {corner.id === "tl" && "Top-Left"}
              {corner.id === "tr" && "Top-Right"}
              {corner.id === "bl" && "Bottom-Left"}
              {corner.id === "br" && "Bottom-Right"}
            </p>
            <p className="text-sm font-medium text-[#1D1D1F]">{corner.label}</p>
          </div>
        ))}
      </div>
    </div>
  );
}
