"use client";

import Image from "next/image";
import { motion } from "framer-motion";

interface NotchiLogoProps {
  size?: "sm" | "md" | "lg" | "xl";
  variant?: "primary" | "white" | "black";
  showText?: boolean;
  className?: string;
}

const sizes = {
  sm: { icon: 24, height: 20 },
  md: { icon: 32, height: 26 },
  lg: { icon: 40, height: 32 },
  xl: { icon: 56, height: 44 },
};

export default function NotchiLogo({
  size = "md",
  variant = "primary",
  showText = true,
  className = "",
}: NotchiLogoProps) {
  const { icon, height } = sizes[size];

  const logoSrc = showText
    ? `/brand/notchi-horizontal-${variant}.svg`
    : `/brand/notchi-symbol-${variant}.svg`;

  return (
    <motion.div
      className={`flex items-center ${className}`}
      whileHover={{ scale: 1.02 }}
      transition={{ type: "spring", stiffness: 400, damping: 25 }}
    >
      <Image
        src={logoSrc}
        alt="Notchi"
        width={showText ? height * 4.9 : icon}
        height={showText ? height : icon}
        className="h-auto"
        priority
      />
    </motion.div>
  );
}

export function NotchiSymbol({
  size = 32,
  variant = "primary",
  className = "",
}: {
  size?: number;
  variant?: "primary" | "white" | "black" | "reverse";
  className?: string;
}) {
  return (
    <Image
      src={`/brand/notchi-symbol-${variant}.svg`}
      alt="Notchi"
      width={size}
      height={size}
      className={className}
    />
  );
}
