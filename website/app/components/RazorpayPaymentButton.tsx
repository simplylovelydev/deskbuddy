"use client";

import { useEffect, useRef } from "react";

export function RazorpayPaymentButton({ buttonId }: { buttonId: string }) {
  const formRef = useRef<HTMLFormElement>(null);

  useEffect(() => {
    const form = formRef.current;
    if (!form) return;

    // Clear previous button on hot reload / re-render
    form.innerHTML = "";

    const script = document.createElement("script");
    script.src = "https://checkout.razorpay.com/v1/payment-button.js";
    script.async = true;
    script.setAttribute("data-payment_button_id", buttonId);

    form.appendChild(script);

    return () => {
      form.innerHTML = "";
    };
  }, [buttonId]);

  return <form ref={formRef} className="inline-flex justify-center" />;
}