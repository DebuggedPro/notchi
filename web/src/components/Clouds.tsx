"use client";

import { motion } from "framer-motion";

export function CloudLeft() {
  return (
    <motion.svg
      className="cloud cloud-left"
      width="200"
      height="80"
      viewBox="0 0 200 80"
      fill="none"
      initial={{ x: -20, opacity: 0 }}
      animate={{ x: 0, opacity: 0.9 }}
      transition={{ duration: 1, delay: 0.3 }}
    >
      {/* Cloud shape - white line art */}
      <path
        d="M40 60C20 60 10 50 10 40C10 25 25 15 45 15C50 5 70 0 90 5C100 2 115 5 125 15C145 15 160 25 160 40C160 55 145 65 125 65C120 70 100 75 80 70C60 75 45 70 40 60Z"
        stroke="white"
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
        fill="none"
        opacity="0.6"
      />
      {/* Inner cloud detail */}
      <path
        d="M50 50C35 50 28 43 28 35C28 25 40 18 55 20C60 12 75 10 90 15C98 12 110 15 118 22"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        fill="none"
        opacity="0.4"
      />
      {/* Dotted wind trail */}
      <path
        d="M165 35 Q180 32, 195 35"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeDasharray="4 6"
        opacity="0.5"
      />
      <path
        d="M170 45 Q185 42, 198 45"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeDasharray="4 6"
        opacity="0.4"
      />
    </motion.svg>
  );
}

export function CloudRight() {
  return (
    <motion.svg
      className="cloud cloud-right"
      width="220"
      height="90"
      viewBox="0 0 220 90"
      fill="none"
      initial={{ x: 20, opacity: 0 }}
      animate={{ x: 0, opacity: 0.9 }}
      transition={{ duration: 1, delay: 0.5 }}
    >
      {/* Cloud shape - white line art */}
      <path
        d="M180 70C200 70 210 58 210 45C210 28 192 16 168 16C162 5 140 0 115 6C103 2 85 6 73 18C50 18 32 30 32 48C32 66 50 78 75 78C82 85 105 90 130 84C155 90 175 84 180 70Z"
        stroke="white"
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
        fill="none"
        opacity="0.6"
      />
      {/* Inner cloud detail */}
      <path
        d="M165 55C182 55 192 46 192 36C192 24 178 15 160 18C154 8 136 5 118 12C108 8 92 12 82 22"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        fill="none"
        opacity="0.4"
      />
      {/* Dotted wind trail */}
      <path
        d="M5 40 Q20 36, 28 40"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeDasharray="4 6"
        opacity="0.5"
      />
      <path
        d="M2 52 Q15 48, 25 52"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeDasharray="4 6"
        opacity="0.4"
      />
    </motion.svg>
  );
}

export function DottedBreeze({ className = "" }: { className?: string }) {
  return (
    <svg
      className={`dotted-breeze ${className}`}
      width="300"
      height="40"
      viewBox="0 0 300 40"
      fill="none"
    >
      <path
        d="M0 20 Q75 10, 150 20 Q225 30, 300 20"
        stroke="white"
        strokeWidth="1.5"
        strokeLinecap="round"
        strokeDasharray="6 10"
        opacity="0.3"
      />
    </svg>
  );
}
