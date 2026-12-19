"use client";

import { motion } from "framer-motion";
import Image from "next/image";

interface MascotProps {
  size?: "xs" | "sm" | "md" | "lg" | "xl";
  animate?: boolean;
  className?: string;
}

const sizes = {
  xs: { width: 24, height: 24 },
  sm: { width: 32, height: 32 },
  md: { width: 48, height: 48 },
  lg: { width: 80, height: 80 },
  xl: { width: 120, height: 120 },
};

const srcSets = {
  xs: "/brand/mascot/notchi-wave-160.webp",
  sm: "/brand/mascot/notchi-wave-160.webp",
  md: "/brand/mascot/notchi-wave-320.webp",
  lg: "/brand/mascot/notchi-wave-640.webp",
  xl: "/brand/mascot/notchi-wave-960.webp",
};

export default function Mascot({
  size = "md",
  animate = true,
  className = "",
}: MascotProps) {
  const { width, height } = sizes[size];
  const src = srcSets[size];

  if (animate) {
    return (
      <motion.div
        className={`relative ${className}`}
        animate={{
          y: [0, -8, 0],
        }}
        transition={{
          duration: 3,
          repeat: Infinity,
          ease: "easeInOut",
        }}
      >
        <Image
          src={src}
          alt="Notchi mascot"
          width={width}
          height={height}
          className="drop-shadow-lg"
          priority={size === "lg" || size === "xl"}
        />
      </motion.div>
    );
  }

  return (
    <div className={`relative ${className}`}>
      <Image
        src={src}
        alt="Notchi mascot"
        width={width}
        height={height}
        className="drop-shadow-lg"
      />
    </div>
  );
}

export function FloatingMascot({ className = "" }: { className?: string }) {
  return (
    <motion.div
      className={`absolute z-30 ${className}`}
      initial={{ opacity: 0, scale: 0.8, y: 20 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      transition={{ duration: 0.6, delay: 0.5 }}
    >
      <motion.div
        animate={{
          y: [0, -12, 0],
          rotate: [0, 3, -3, 0],
        }}
        transition={{
          duration: 4,
          repeat: Infinity,
          ease: "easeInOut",
        }}
      >
        <Image
          src="/brand/mascot/notchi-wave-640.webp"
          alt="Notchi mascot"
          width={100}
          height={100}
          className="drop-shadow-2xl"
          priority
        />
        {/* Speech bubble */}
        <motion.div
          className="absolute -top-8 left-1/2 -translate-x-1/2 bg-white rounded-full px-3 py-1 shadow-lg text-xs font-medium text-[#1D1D1F] whitespace-nowrap"
          initial={{ opacity: 0, scale: 0 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ delay: 1.2, duration: 0.3 }}
        >
          <span className="text-[#3B82F6]">Hey!</span>
        </motion.div>
      </motion.div>
    </motion.div>
  );
}

export function BadgeMascot() {
  return (
    <motion.div
      className="relative w-6 h-6 -ml-1"
      animate={{
        y: [0, -2, 0],
      }}
      transition={{
        duration: 2,
        repeat: Infinity,
        ease: "easeInOut",
      }}
    >
      <Image
        src="/brand/mascot/notchi-wave-160.webp"
        alt=""
        width={24}
        height={24}
        className="drop-shadow-sm"
      />
    </motion.div>
  );
}
