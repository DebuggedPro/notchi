"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { playHoverTick, playClickPop, playSuccessChime } from "@/lib/sound";

const INTEREST_OPTIONS = [
  { id: "macos", label: "macOS App", icon: "/icons/apple.svg" },
  { id: "iphone", label: "iPhone Portal", icon: "/icons/smartphone.svg" },
  { id: "beta", label: "Beta Releases", icon: "/icons/flask.svg" },
];

export function Waitlist() {
  const [email, setEmail] = useState("");
  const [interests, setInterests] = useState<string[]>([]);
  const [status, setStatus] = useState<"idle" | "loading" | "success" | "error">("idle");
  const [message, setMessage] = useState("");

  const toggleInterest = (id: string) => {
    playClickPop();
    setInterests((prev) =>
      prev.includes(id) ? prev.filter((i) => i !== id) : [...prev, id]
    );
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    playClickPop();

    if (!email.trim()) {
      setStatus("error");
      setMessage("Please enter your email address.");
      return;
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      setStatus("error");
      setMessage("Please enter a valid email address.");
      return;
    }

    setStatus("loading");

    try {
      const res = await fetch("/api/waitlist", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: email.trim(), interests }),
      });

      const data = await res.json();

      if (data.ok) {
        setStatus("success");
        setMessage(data.message);
        playSuccessChime();
      } else {
        setStatus("error");
        setMessage(data.message || "Something went wrong. Please try again.");
      }
    } catch {
      setStatus("error");
      setMessage("Network error. Please check your connection and try again.");
    }
  };

  return (
    <section
      id="waitlist"
      className="py-24 sm:py-32 px-4 sm:px-6 relative overflow-hidden"
    >
      <div className="absolute inset-0 bg-gradient-to-b from-sky-100/50 via-peach-100/30 to-transparent pointer-events-none" />

      <div className="relative max-w-2xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.6 }}
          className="text-center mb-10"
        >
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-sky-100/80 text-sky-600 text-sm font-medium mb-4">
            <img src="/icons/gift.svg" alt="" className="w-4 h-4" />
            100% Open Source & Free Forever
          </div>

          <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-ink mb-4">
            Join Early Access
          </h2>

          <p className="text-lg text-ink-light max-w-xl mx-auto">
            Get notified when new macOS builds, iPhone Portal updates, and beta
            features drop. No spam — just updates when it matters.
          </p>
        </motion.div>

        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ delay: 0.1, duration: 0.5 }}
          className="relative p-8 sm:p-10 glass rounded-3xl"
        >
          <div className="absolute -top-8 right-4 sm:right-8">
            <motion.img
              src="/icons/mascot.svg"
              alt="Notchi mascot"
              className="w-16 h-16"
              animate={{ y: [0, -6, 0] }}
              transition={{ duration: 2, repeat: Infinity, ease: "easeInOut" }}
            />
          </div>

          <AnimatePresence mode="wait">
            {status === "success" ? (
              <motion.div
                key="success"
                initial={{ opacity: 0, scale: 0.9 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0, scale: 0.9 }}
                className="text-center py-8"
              >
                <motion.div
                  initial={{ scale: 0 }}
                  animate={{ scale: 1 }}
                  transition={{ type: "spring", duration: 0.5, bounce: 0.4 }}
                  className="w-20 h-20 mx-auto mb-6 rounded-full bg-gradient-to-br from-green-400 to-green-500 flex items-center justify-center"
                >
                  <img
                    src="/icons/check.svg"
                    alt=""
                    className="w-10 h-10 invert"
                  />
                </motion.div>

                <h3 className="text-2xl font-bold text-ink mb-2">
                  You're on the list!
                </h3>
                <p className="text-ink-light mb-6">{message}</p>

                <div className="flex flex-wrap items-center justify-center gap-4">
                  <motion.a
                    href="#download"
                    className="inline-flex items-center gap-2 px-5 py-2.5 bg-ink text-white rounded-full text-sm font-medium"
                    whileHover={{ scale: 1.02 }}
                    whileTap={{ scale: 0.96 }}
                    onClick={playClickPop}
                  >
                    <img src="/icons/download.svg" alt="" className="w-4 h-4 invert" />
                    Download v0.1.1 Now
                  </motion.a>

                  <motion.a
                    href="https://github.com/DebuggedPro/notchi"
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-2 px-5 py-2.5 bg-white/80 text-ink rounded-full text-sm font-medium border border-ink/10"
                    whileHover={{ scale: 1.02 }}
                    whileTap={{ scale: 0.96 }}
                    onClick={playClickPop}
                  >
                    <img src="/icons/github.svg" alt="" className="w-4 h-4" />
                    Star on GitHub
                  </motion.a>
                </div>
              </motion.div>
            ) : (
              <motion.form
                key="form"
                onSubmit={handleSubmit}
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
              >
                <div className="mb-6">
                  <label htmlFor="email" className="sr-only">
                    Email address
                  </label>
                  <div className="relative">
                    <img
                      src="/icons/mail.svg"
                      alt=""
                      className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 opacity-40"
                    />
                    <input
                      type="email"
                      id="email"
                      name="email"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      placeholder="your@email.com"
                      className="w-full pl-12 pr-4 py-4 rounded-xl bg-white/80 border border-white/50 text-ink placeholder:text-ink-muted focus:outline-none focus:ring-2 focus:ring-sky-500/50 transition-all"
                      disabled={status === "loading"}
                    />
                  </div>
                </div>

                <div className="mb-6">
                  <p className="text-sm text-ink-light mb-3">
                    I'm interested in (optional):
                  </p>
                  <div className="flex flex-wrap gap-2">
                    {INTEREST_OPTIONS.map((option) => (
                      <motion.button
                        key={option.id}
                        type="button"
                        onClick={() => toggleInterest(option.id)}
                        onMouseEnter={playHoverTick}
                        className={`inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-medium border transition-all ${
                          interests.includes(option.id)
                            ? "bg-sky-500 text-white border-sky-500"
                            : "bg-white/60 text-ink-light border-white/50 hover:border-sky-200"
                        }`}
                        whileHover={{ scale: 1.02 }}
                        whileTap={{ scale: 0.96 }}
                      >
                        <img
                          src={option.icon}
                          alt=""
                          className={`w-4 h-4 ${
                            interests.includes(option.id) ? "invert" : ""
                          }`}
                        />
                        {option.label}
                      </motion.button>
                    ))}
                  </div>
                </div>

                {status === "error" && (
                  <motion.p
                    initial={{ opacity: 0, y: -10 }}
                    animate={{ opacity: 1, y: 0 }}
                    className="text-red-500 text-sm mb-4"
                  >
                    {message}
                  </motion.p>
                )}

                <motion.button
                  type="submit"
                  disabled={status === "loading"}
                  className="w-full py-4 px-6 bg-sky-500 hover:bg-sky-600 disabled:bg-sky-400 text-white rounded-xl font-medium transition-colors flex items-center justify-center gap-2"
                  whileHover={{ scale: status === "loading" ? 1 : 1.01 }}
                  whileTap={{ scale: status === "loading" ? 1 : 0.98 }}
                  onMouseEnter={playHoverTick}
                >
                  {status === "loading" ? (
                    <>
                      <motion.div
                        className="w-5 h-5 border-2 border-white/30 border-t-white rounded-full"
                        animate={{ rotate: 360 }}
                        transition={{
                          duration: 1,
                          repeat: Infinity,
                          ease: "linear",
                        }}
                      />
                      Joining...
                    </>
                  ) : (
                    <>
                      <img src="/icons/arrow-right.svg" alt="" className="w-5 h-5 invert" />
                      Join Free Waitlist
                    </>
                  )}
                </motion.button>

                <p className="mt-4 text-center text-xs text-ink-muted">
                  No credit card required. No spam. Unsubscribe anytime.
                </p>
              </motion.form>
            )}
          </AnimatePresence>
        </motion.div>
      </div>
    </section>
  );
}
