"use client";

import { useState, useEffect, useCallback } from "react";
import { motion, AnimatePresence, useAnimation } from "framer-motion";
import Image from "next/image";
import { useMascot, MascotReaction } from "@/lib/mascotContext";
import { sounds, playClickPop } from "@/lib/sound";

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

const REACTIONS: MascotReaction[] = ["wave", "jump", "spin", "nod", "celebrate"];

interface Sparkle {
  id: number;
  x: number;
  y: number;
  size: number;
  color: string;
  delay: number;
}

const SPARKLE_COLORS = ["#fbbf24", "#f472b6", "#a78bfa", "#38bdf8", "#34d399"];

function SparkleEffect({ active }: { active: boolean }) {
  const [sparkles, setSparkles] = useState<Sparkle[]>([]);

  useEffect(() => {
    if (!active) return;
    
    const newSparkles: Sparkle[] = Array.from({ length: 12 }, (_, i) => ({
      id: i,
      x: Math.random() * 100 - 50,
      y: Math.random() * 100 - 50,
      size: 4 + Math.random() * 8,
      color: SPARKLE_COLORS[Math.floor(Math.random() * SPARKLE_COLORS.length)],
      delay: Math.random() * 0.2,
    }));

    const frameId = requestAnimationFrame(() => setSparkles(newSparkles));
    const timer = setTimeout(() => setSparkles([]), 1000);
    
    return () => {
      cancelAnimationFrame(frameId);
      clearTimeout(timer);
    };
  }, [active]);

  return (
    <AnimatePresence>
      {sparkles.map((sparkle) => (
        <motion.div
          key={sparkle.id}
          className="absolute pointer-events-none z-50"
          style={{
            width: sparkle.size,
            height: sparkle.size,
            backgroundColor: sparkle.color,
            borderRadius: "50%",
            left: "50%",
            top: "50%",
          }}
          initial={{ opacity: 1, scale: 0, x: 0, y: 0 }}
          animate={{
            opacity: [1, 1, 0],
            scale: [0, 1.2, 0.5],
            x: sparkle.x,
            y: sparkle.y,
          }}
          exit={{ opacity: 0 }}
          transition={{
            duration: 0.8,
            delay: sparkle.delay,
            ease: "easeOut",
          }}
        />
      ))}
    </AnimatePresence>
  );
}

function ReactionBar({
  onReaction,
  visible,
}: {
  onReaction: (r: MascotReaction) => void;
  visible: boolean;
}) {
  return (
    <AnimatePresence>
      {visible && (
        <motion.div
          initial={{ opacity: 0, y: 10, scale: 0.9 }}
          animate={{ opacity: 1, y: 0, scale: 1 }}
          exit={{ opacity: 0, y: 10, scale: 0.9 }}
          transition={{ type: "spring", duration: 0.3 }}
          className="absolute -bottom-14 left-1/2 -translate-x-1/2 flex gap-1 p-1.5 bg-white/95 backdrop-blur-sm rounded-full shadow-lg border border-black/5 z-50"
        >
          {REACTIONS.map((r) => (
            <motion.button
              key={r}
              onClick={(e) => {
                e.stopPropagation();
                playClickPop();
                onReaction(r);
              }}
              className="px-2.5 py-1 text-xs font-medium text-[#6E6E73] hover:text-[#1D1D1F] hover:bg-black/5 rounded-full transition-colors capitalize"
              whileHover={{ scale: 1.05 }}
              whileTap={{ scale: 0.95 }}
            >
              {r}
            </motion.button>
          ))}
        </motion.div>
      )}
    </AnimatePresence>
  );
}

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

export function InteractiveMascot({ className = "" }: { className?: string }) {
  const { reaction, triggerMascot, speechBubble } = useMascot();
  const [clickIndex, setClickIndex] = useState(0);
  const [showReactionBar, setShowReactionBar] = useState(false);
  const [showCelebrate, setShowCelebrate] = useState(false);
  const controls = useAnimation();

  useEffect(() => {
    const handleEvent = (e: CustomEvent<{ reaction: MascotReaction }>) => {
      triggerMascot(e.detail.reaction);
    };

    window.addEventListener("mascot-trigger", handleEvent as EventListener);
    return () => window.removeEventListener("mascot-trigger", handleEvent as EventListener);
  }, [triggerMascot]);

  useEffect(() => {
    if (reaction === "idle") {
      controls.start({ rotate: 0, scale: 1, y: 0, scaleX: 1, scaleY: 1 });
      return;
    }

    switch (reaction) {
      case "wave":
        sounds.wave();
        controls.start({
          rotate: [0, -15, 15, -10, 10, 0],
          y: [0, -5, 0, -3, 0],
          transition: { duration: 0.6, ease: "easeInOut" },
        });
        break;

      case "jump":
        sounds.jump();
        controls.start({
          y: [0, -30, 0],
          scaleX: [1, 0.9, 1.1, 1],
          scaleY: [1, 1.2, 0.85, 1],
          transition: { duration: 0.5, times: [0, 0.4, 0.7, 1], ease: "easeOut" },
        });
        break;

      case "spin":
        sounds.spin();
        controls.start({
          rotate: [0, 360],
          scale: [1, 1.1, 1],
          transition: { duration: 0.5, ease: "easeInOut" },
        });
        break;

      case "nod":
        sounds.nod();
        controls.start({
          y: [0, -8, 0, -6, 0],
          rotate: [0, -3, 0, -2, 0],
          transition: { duration: 0.4, ease: "easeInOut" },
        });
        break;

      case "celebrate":
        sounds.celebrate();
        requestAnimationFrame(() => {
          setShowCelebrate(true);
          setTimeout(() => setShowCelebrate(false), 1000);
        });
        controls.start({
          y: [0, -25, 0],
          rotate: [0, 360],
          scale: [1, 1.15, 1],
          transition: { duration: 0.7, ease: "easeOut" },
        });
        break;
    }
  }, [reaction, controls]);

  const handleMascotClick = useCallback(() => {
    playClickPop();
    const nextReaction = REACTIONS[clickIndex % REACTIONS.length];
    triggerMascot(nextReaction);
    setClickIndex((prev) => prev + 1);
  }, [clickIndex, triggerMascot]);

  const handleOrbClick = useCallback((e: React.MouseEvent) => {
    e.stopPropagation();
    playClickPop();
    triggerMascot("celebrate");
  }, [triggerMascot]);

  const handleDirectReaction = useCallback((r: MascotReaction) => {
    triggerMascot(r);
  }, [triggerMascot]);

  return (
    <div
      className={`relative cursor-pointer select-none ${className}`}
      onMouseEnter={() => setShowReactionBar(true)}
      onMouseLeave={() => setShowReactionBar(false)}
    >
      <motion.div
        onClick={handleMascotClick}
        animate={controls}
        className="relative"
        whileHover={{ scale: 1.05 }}
        style={{ transformOrigin: "center bottom" }}
      >
        <SparkleEffect active={showCelebrate} />
        
        <Image
          src="/brand/mascot/notchi-wave-640.webp"
          alt="Notchi mascot"
          width={100}
          height={100}
          className="drop-shadow-2xl"
          priority
        />

        {/* Glowing orb hotspot at top of mascot */}
        <motion.button
          onClick={handleOrbClick}
          className="absolute -top-1 left-1/2 -translate-x-1/2 w-6 h-6 rounded-full cursor-pointer z-10"
          style={{ background: "radial-gradient(circle, rgba(59, 130, 246, 0.6) 0%, rgba(59, 130, 246, 0.2) 70%, transparent 100%)" }}
          whileHover={{ scale: 1.4 }}
          whileTap={{ scale: 0.9 }}
          animate={{
            boxShadow: [
              "0 0 8px 2px rgba(59, 130, 246, 0.4)",
              "0 0 16px 4px rgba(59, 130, 246, 0.6)",
              "0 0 8px 2px rgba(59, 130, 246, 0.4)",
            ],
          }}
          transition={{ duration: 1.5, repeat: Infinity, ease: "easeInOut" }}
          aria-label="Trigger celebrate"
        />
      </motion.div>

      {/* Speech bubble */}
      <AnimatePresence>
        {speechBubble && (
          <motion.div
            initial={{ opacity: 0, scale: 0.8, y: 10 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.8 }}
            transition={{ type: "spring", duration: 0.3, bounce: 0.4 }}
            className="absolute -top-10 left-1/2 -translate-x-1/2 px-3 py-1.5 bg-white rounded-full shadow-lg text-sm font-medium whitespace-nowrap border border-black/5 z-50"
          >
            {speechBubble}
            <div className="absolute top-full left-1/2 -translate-x-1/2 -mt-1 w-0 h-0 border-l-4 border-r-4 border-t-4 border-transparent border-t-white" />
          </motion.div>
        )}
      </AnimatePresence>

      <ReactionBar onReaction={handleDirectReaction} visible={showReactionBar} />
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
      <InteractiveMascot />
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
