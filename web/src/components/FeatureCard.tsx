"use client";

import { useRef } from "react";
import { motion, useMotionValue, useSpring } from "framer-motion";
import { useMouse } from "@/hooks/useMouse";
import { playHoverTick, playClickPop } from "@/lib/sound";

interface FeatureCardProps {
  icon: string;
  title: string;
  description: string;
  className?: string;
}

export function FeatureCard({ icon, title, description, className = "" }: FeatureCardProps) {
  const cardRef = useRef<HTMLDivElement>(null);
  const { x, y, isInside } = useMouse(cardRef);

  const mouseX = useMotionValue(0.5);
  const mouseY = useMotionValue(0.5);

  const rotateX = useSpring(useMotionValue(0), { stiffness: 150, damping: 20 });
  const rotateY = useSpring(useMotionValue(0), { stiffness: 150, damping: 20 });

  const handleMouseMove = () => {
    if (!isInside) return;
    mouseX.set(x);
    mouseY.set(y);
    rotateX.set((y - 0.5) * -10);
    rotateY.set((x - 0.5) * 10);
  };

  const handleMouseLeave = () => {
    rotateX.set(0);
    rotateY.set(0);
  };


  return (
    <motion.div
      ref={cardRef}
      className={`relative p-6 sm:p-8 rounded-3xl glass overflow-hidden feature-card ${className}`}
      style={{
        rotateX,
        rotateY,
        transformStyle: "preserve-3d",
        perspective: 1000,
      }}
      onMouseMove={handleMouseMove}
      onMouseLeave={handleMouseLeave}
      onMouseEnter={playHoverTick}
      onClick={playClickPop}
      whileTap={{ scale: 0.98 }}
    >
      {isInside && (
        <motion.div
          className="pointer-events-none absolute inset-0 opacity-50"
          style={{
            background: `radial-gradient(400px circle at ${x * 100}% ${y * 100}%, rgba(14, 165, 233, 0.15), transparent 60%)`,
          }}
        />
      )}

      <div className="relative z-10">
        <div className="w-14 h-14 sm:w-16 sm:h-16 rounded-2xl bg-gradient-to-br from-sky-100 to-sky-50 flex items-center justify-center mb-5 shadow-sm">
          <img src={icon} alt="" className="w-8 h-8" />
        </div>

        <h3 className="text-xl sm:text-2xl font-semibold text-ink mb-3">{title}</h3>
        <p className="text-ink-light leading-relaxed">{description}</p>
      </div>
    </motion.div>
  );
}
