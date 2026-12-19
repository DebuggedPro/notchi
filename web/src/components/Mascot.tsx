"use client";

import { useState, useEffect, useCallback } from "react";
import { motion, AnimatePresence, useAnimation } from "framer-motion";
import { useMascot, MascotReaction } from "@/lib/mascotContext";
import { sounds, playClickPop } from "@/lib/sound";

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
    if (active) {
      const newSparkles: Sparkle[] = [];
      for (let i = 0; i < 12; i++) {
        newSparkles.push({
          id: i,
          x: Math.random() * 80 - 40,
          y: Math.random() * 80 - 40,
          size: 4 + Math.random() * 8,
          color: SPARKLE_COLORS[Math.floor(Math.random() * SPARKLE_COLORS.length)],
          delay: Math.random() * 0.2,
        });
      }
      setSparkles(newSparkles);
      
      const timer = setTimeout(() => setSparkles([]), 1000);
      return () => clearTimeout(timer);
    }
  }, [active]);

  return (
    <AnimatePresence>
      {sparkles.map((sparkle) => (
        <motion.div
          key={sparkle.id}
          className="absolute pointer-events-none"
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
          className="absolute -bottom-14 left-1/2 -translate-x-1/2 flex gap-1 p-1.5 bg-white/90 backdrop-blur-sm rounded-full shadow-lg border border-white/50"
        >
          {REACTIONS.map((r) => (
            <motion.button
              key={r}
              onClick={(e) => {
                e.stopPropagation();
                playClickPop();
                onReaction(r);
              }}
              className="px-2.5 py-1 text-xs font-medium text-ink-light hover:text-ink hover:bg-sky-50 rounded-full transition-colors capitalize"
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

export function Mascot() {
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
        setShowCelebrate(true);
        controls.start({
          y: [0, -25, 0],
          rotate: [0, 360],
          scale: [1, 1.15, 1],
          transition: { duration: 0.7, ease: "easeOut" },
        });
        setTimeout(() => setShowCelebrate(false), 1000);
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
      className="relative cursor-pointer select-none"
      onMouseEnter={() => setShowReactionBar(true)}
      onMouseLeave={() => setShowReactionBar(false)}
      onFocus={() => setShowReactionBar(true)}
      onBlur={() => setShowReactionBar(false)}
    >
      <motion.div
        onClick={handleMascotClick}
        animate={controls}
        className="relative w-20 h-20"
        whileHover={{ scale: 1.05 }}
        style={{ transformOrigin: "center bottom" }}
      >
        <SparkleEffect active={showCelebrate} />

        <svg viewBox="0 0 80 80" fill="none" className="w-full h-full">
          <defs>
            <linearGradient id="mascotGradInteractive" x1="12" y1="26" x2="68" y2="74" gradientUnits="userSpaceOnUse">
              <stop stopColor="#e0f2fe" />
              <stop offset="1" stopColor="#bae6fd" />
            </linearGradient>
            <radialGradient id="orbGlow" cx="50%" cy="50%" r="50%">
              <stop offset="0%" stopColor="#38bdf8" />
              <stop offset="100%" stopColor="#0ea5e9" />
            </radialGradient>
          </defs>

          <path
            d="M28 26c-4-8 4-14 12-10"
            stroke="#0ea5e9"
            strokeWidth="3"
            strokeLinecap="round"
          />
          <path
            d="M52 26c4-8-4-14-12-10"
            stroke="#38bdf8"
            strokeWidth="3"
            strokeLinecap="round"
          />

          <ellipse cx="40" cy="50" rx="28" ry="24" fill="url(#mascotGradInteractive)" />
          <ellipse cx="40" cy="48" rx="24" ry="20" fill="#fff" />

          <ellipse cx="32" cy="44" rx="6" ry="7" fill="#1a1a2e" />
          <ellipse cx="48" cy="44" rx="6" ry="7" fill="#1a1a2e" />
          <circle cx="34" cy="42" r="2" fill="#fff" />
          <circle cx="50" cy="42" r="2" fill="#fff" />

          <ellipse cx="40" cy="54" rx="4" ry="2" fill="#f9a86a" />
          <path
            d="M36 58c0 0 2 3 4 3s4-3 4-3"
            stroke="#1a1a2e"
            strokeWidth="2"
            strokeLinecap="round"
          />

          <ellipse cx="22" cy="50" rx="6" ry="4" fill="#fbc89a" opacity="0.6" />
          <ellipse cx="58" cy="50" rx="6" ry="4" fill="#fbc89a" opacity="0.6" />
        </svg>

        <motion.div
          onClick={handleOrbClick}
          className="absolute top-1 left-1/2 -translate-x-1/2 w-5 h-5 cursor-pointer"
          whileHover={{ scale: 1.3 }}
          whileTap={{ scale: 0.9 }}
        >
          <motion.div
            className="w-full h-full rounded-full"
            style={{ background: "radial-gradient(circle, #38bdf8 0%, #0ea5e9 100%)" }}
            animate={{
              boxShadow: [
                "0 0 8px 2px rgba(56, 189, 248, 0.4)",
                "0 0 12px 4px rgba(56, 189, 248, 0.6)",
                "0 0 8px 2px rgba(56, 189, 248, 0.4)",
              ],
            }}
            transition={{ duration: 1.5, repeat: Infinity, ease: "easeInOut" }}
          />
        </motion.div>
      </motion.div>

      <AnimatePresence>
        {speechBubble && (
          <motion.div
            initial={{ opacity: 0, scale: 0.8, y: 10 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.8 }}
            transition={{ type: "spring", duration: 0.3, bounce: 0.4 }}
            className="absolute -top-10 left-1/2 -translate-x-1/2 px-3 py-1.5 bg-white rounded-full shadow-lg text-sm font-medium whitespace-nowrap border border-sky-100"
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
