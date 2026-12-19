"use client";

import { useState, useRef } from "react";
import { motion, useMotionValue, useSpring, useTransform } from "framer-motion";
import { playHoverTick, playClickPop } from "@/lib/sound";

interface DockItem {
  id: string;
  label: string;
  icon: string;
  href: string;
}

const DOCK_ITEMS: DockItem[] = [
  { id: "home", label: "Home", icon: "/icons/home.svg", href: "#" },
  { id: "features", label: "Features", icon: "/icons/grid.svg", href: "#features" },
  { id: "download", label: "Download", icon: "/icons/download.svg", href: "#download" },
  { id: "waitlist", label: "Waitlist", icon: "/icons/bell.svg", href: "#waitlist" },
  { id: "github", label: "GitHub", icon: "/icons/github.svg", href: "https://github.com/DebuggedPro/notchi" },
];

function DockIcon({
  item,
  mouseX,
}: {
  item: DockItem;
  mouseX: ReturnType<typeof useMotionValue<number>>;
}) {
  const ref = useRef<HTMLAnchorElement>(null);
  const [hovered, setHovered] = useState(false);

  const distance = useTransform(mouseX, (val) => {
    const bounds = ref.current?.getBoundingClientRect() ?? { x: 0, width: 0 };
    return val - bounds.x - bounds.width / 2;
  });

  const widthSync = useTransform(distance, [-150, 0, 150], [48, 72, 48]);
  const width = useSpring(widthSync, {
    mass: 0.1,
    stiffness: 150,
    damping: 12,
  });

  return (
    <motion.a
      ref={ref}
      href={item.href}
      target={item.id === "github" ? "_blank" : undefined}
      rel={item.id === "github" ? "noopener noreferrer" : undefined}
      className="relative flex items-end justify-center"
      style={{ width, height: width }}
      onMouseEnter={() => {
        setHovered(true);
        playHoverTick();
      }}
      onMouseLeave={() => setHovered(false)}
      onClick={playClickPop}
      whileTap={{ scale: 0.9 }}
    >
      <motion.div
        className="w-full h-full rounded-xl bg-white/80 backdrop-blur-sm shadow-lg flex items-center justify-center border border-white/50"
        whileHover={{ y: -8 }}
        transition={{ type: "spring", stiffness: 400, damping: 25 }}
      >
        <img
          src={item.icon}
          alt={item.label}
          className="w-1/2 h-1/2 object-contain"
        />
      </motion.div>

      {hovered && (
        <motion.div
          initial={{ opacity: 0, y: 10, scale: 0.8 }}
          animate={{ opacity: 1, y: 0, scale: 1 }}
          exit={{ opacity: 0, y: 10 }}
          className="absolute -top-10 left-1/2 -translate-x-1/2 px-3 py-1.5 bg-ink text-white text-xs font-medium rounded-md whitespace-nowrap"
        >
          {item.label}
          <div className="absolute top-full left-1/2 -translate-x-1/2 -mt-1 w-0 h-0 border-l-4 border-r-4 border-t-4 border-transparent border-t-ink" />
        </motion.div>
      )}
    </motion.a>
  );
}

export function Dock() {
  const mouseX = useMotionValue(Infinity);

  return (
    <motion.div
      initial={{ opacity: 0, y: 50 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ delay: 0.6, duration: 0.5 }}
      className="fixed bottom-6 left-1/2 -translate-x-1/2 z-40"
    >
      <motion.div
        onMouseMove={(e) => mouseX.set(e.pageX)}
        onMouseLeave={() => mouseX.set(Infinity)}
        className="flex items-end gap-2 px-4 py-3 bg-white/60 backdrop-blur-xl rounded-2xl border border-white/50 shadow-2xl"
      >
        {DOCK_ITEMS.map((item) => (
          <DockIcon key={item.id} item={item} mouseX={mouseX} />
        ))}
      </motion.div>
    </motion.div>
  );
}
