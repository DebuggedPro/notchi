import { NextResponse } from "next/server";

interface WaitlistRequest {
  email: string;
  interests?: string[];
}

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export async function POST(request: Request) {
  try {
    const body: WaitlistRequest = await request.json();
    const { email, interests = [] } = body;

    if (!email || typeof email !== "string") {
      return NextResponse.json(
        { ok: false, message: "Email is required." },
        { status: 400 }
      );
    }

    const trimmedEmail = email.trim().toLowerCase();

    if (!EMAIL_REGEX.test(trimmedEmail)) {
      return NextResponse.json(
        { ok: false, message: "Please enter a valid email address." },
        { status: 400 }
      );
    }

    if (trimmedEmail.length > 320) {
      return NextResponse.json(
        { ok: false, message: "Email address is too long." },
        { status: 400 }
      );
    }

    const validInterests = ["macos", "iphone", "beta"];
    const sanitizedInterests = Array.isArray(interests)
      ? interests.filter(
          (i) => typeof i === "string" && validInterests.includes(i)
        )
      : [];

    console.log(
      `[Waitlist] New signup: ${trimmedEmail}, interests: ${sanitizedInterests.join(", ") || "none"}`
    );

    return NextResponse.json({
      ok: true,
      message:
        "Welcome aboard! We'll notify you when new builds and features are ready.",
    });
  } catch (error) {
    console.error("[Waitlist] Error processing request:", error);
    return NextResponse.json(
      { ok: false, message: "Invalid request format." },
      { status: 400 }
    );
  }
}
