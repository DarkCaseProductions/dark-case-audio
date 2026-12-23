
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SECRET_KEYS = JSON.parse(
  Deno.env.get("SUPABASE_SECRET_KEYS")!
);
const STRIPE_SECRET_KEY = Deno.env.get("STRIPE_SECRET_KEY")!;

const supabase = createClient(
  SUPABASE_URL,
  SUPABASE_SECRET_KEYS["default"]
);

const PRICE_GWRYCH = "price_1UIvBTEN1Fq6CXEW7EbpgB07";
const PRICE_WOMEN = "price_1UKHvlEN1Fq6CXEWaRPdvkcF";
const PRICE_FALSELY = "price_1UKJqjEN1Fq6CXEWQyhguyjZ";
const PRICE_ESSEX = "price_1UKLcbEN1Fq6CXEWtCReYegY";
const PRICE_PATRICK_TATE = "price_1UL0FbEN1Fq6CXEWwEoiTYwW";
const PRICE_ALLEGATION = "price_1UOk9qEN1Fq6CXEWYD3aB1bR";
const PRICE_PARANORMAL = "price_1UPRcMEN1Fq6CXEWymgDQ9oa";
const PRICE_DETECTIVE = "price_1UPSzVEN1Fq6CXEWO60P1M3F";
const PRICE_DETECTIVE_VOL2 = "price_1UPTmdEN1Fq6CXEWg4riJyc6";
const PRICE_CRIME_PARANORMAL = "price_1UPUT1EN1Fq6CXEW8Xy39NF5";
const PRICE_CRIMES_CHILDREN = "price_1UPVqrEN1Fq6CXEWHqtwXKgV";
const PRICE_MURDER_HOMICIDE = "price_1UPW84EN1Fq6CXEWboNXYYDL";
const PRICE_FORENSIC_FILES = "price_1UPWXrEN1Fq6CXEWtLt5sN0M";
const PRICE_FORENSIC_FILES_VOL2 = "price_1UPXDlEN1Fq6CXEWxUiE8sh9";
const PRICE_STRANGEST_CRIMES = "price_1UQUc6EN1Fq6CXEWm2t2xSyw";
const PRICE_ART_OF_DECEPTION = "price_1UXQTPEN1Fq6CXEWYzmDJPH5";
const PRICE_PARANORMAL_TOOLKIT = "price_1UXX4jEN1Fq6CXEWG1R2yu3a";
const PRICE_CONSUMED_BY_FIRE = "price_1UYUQrEN1Fq6CXEWrmHhi6he";
const PRICE_RUSSELL_BRAND = "price_1UZukQEN1Fq6CXEWC4eXgoq4";
const PRICE_ELEANOR_WILLIAMS = "price_1UbifqEN1Fq6CXEW3HtSjYXN";
const PRICE_WORKSHOP_VOL1 = "price_1UihVaEN1Fq6CXEWh3vbWh2W";
const PRICE_WORKSHOP_VOL2 = "price_1UiihYEN1Fq6CXEWsiqqphj6";
const PRICE_HAUNTED_PLACES = "price_1UjIUqEN1Fq6CXEWcZG5GLhb";
const PRICE_BAGBY = "price_1UptB5EN1Fq6CXEWsgQAfQGI";

const ZIP_FALSELY = "Falsely Accused - Step By Step Guide.zip";
const ZIP_ESSEX = "The essex Boys - Case File.zip";
const ZIP_GWRYCH = "Uncovering the ghosts of Gwrych Castle.zip";
const ZIP_WOMEN = "The Women Who Crossed The Line.zip";
const ZIP_PATRICK_TATE = "Before Rettendon - Patrick Tate.zip";
const ZIP_ALLEGATION = "When An Allegation.zip";
const ZIP_PARANORMAL = "Paranormal Files Vol 1.zip";
const ZIP_DETECTIVE = "THE DETECTIVE Vol.1.zip";
const ZIP_DETECTIVE_VOL2 = "THE DETECTIVE Vol.2.zip";
const ZIP_CRIME_PARANORMAL = "Crime and the Paranormal Vol. 1.zip";
const ZIP_CRIMES_CHILDREN = "Crimes Against Children Vol 1.zip";
const ZIP_MURDER_HOMICIDE = "Murder and Homicide Vol.1.zip";
const ZIP_FORENSIC_FILES = "The Forensic Files Vol.1.zip";
const ZIP_FORENSIC_FILES_VOL2 = "The Forensic Files Vol. 2.zip";
const ZIP_STRANGEST_CRIMES = "The Strangest Crimes UK.zip";
const ZIP_ART_OF_DECEPTION = "Dark Case Audio_ The Art of Deception.zip";
const ZIP_PARANORMAL_TOOLKIT = "Dark Paranormal Investigators Toolkit.zip";
const ZIP_CONSUMED_BY_FIRE = "Consumed by Fire.zip";
const ZIP_RUSSELL_BRAND = "Russell Brand The Fall From Fame.zip";
const ZIP_ELEANOR_WILLIAMS = "A Story of Lies_ The Eleanor Williams Case.zip";
const ZIP_WORKSHOP_VOL1 = "Paranormal Investigators Workshop Vol 1.zip";
const ZIP_WORKSHOP_VOL2 = "Paranormal Investigator s Workshop Vol 2.zip";
const ZIP_HAUNTED_PLACES = "Dark Case_ Haunted Places.zip";
const ZIP_BAGBY = "Bagby.zip";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS"
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json; charset=utf-8"
    }
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: corsHeaders
    });
  }

  try {
    const url = new URL(req.url);
    const sessionId = url.searchParams.get("session_id");

    if (!sessionId) {
      return jsonResponse(
        {
          ok: false,
          error: "No payment session was supplied."
        },
        400
      );
    }

    if (!STRIPE_SECRET_KEY) {
      throw new Error("Stripe secret key is not configured.");
    }

    const stripeResponse = await fetch(
      `https://api.stripe.com/v1/checkout/sessions/${encodeURIComponent(sessionId)}?expand[]=line_items.data.price`,
      {
        headers: {
          Authorization: `Bearer ${STRIPE_SECRET_KEY}`
        }
      }
    );

    if (stripeResponse.status === 404) {
      return jsonResponse(
        {
          ok: false,
          error: "Payment not verified."
        },
        404
      );
    }

    if (!stripeResponse.ok) {
      throw new Error(
        `Unable to verify the Stripe payment. Stripe API status: ${stripeResponse.status}`
      );
    }

    const session = await stripeResponse.json();

    if (
      session.payment_status !== "paid" ||
      session.mode !== "payment" ||
      session.currency !== "gbp"
    ) {
      return jsonResponse(
        {
          ok: false,
          error: "Payment not verified."
        },
        402
      );
    }

    const lineItems = session.line_items?.data || [];

    if (lineItems.length !== 1) {
      return jsonResponse(
        {
          ok: false,
          error: "Payment not verified."
        },
        402
      );
    }

    const priceId = lineItems[0]?.price?.id;

    let zipFile = "";
    let title = "";

    if (priceId === PRICE_GWRYCH) {
      zipFile = ZIP_GWRYCH;
      title = "Uncovering the Ghosts of Gwrych Castle";

    } else if (priceId === PRICE_ESSEX) {
      zipFile = ZIP_ESSEX;
      title = "The Essex Boys - Case File";

    } else if (priceId === PRICE_FALSELY) {
      zipFile = ZIP_FALSELY;
      title = "Falsely Accused - Step By Step Guide";

    } else if (priceId === PRICE_WOMEN) {
      zipFile = ZIP_WOMEN;
      title = "The Women Who Crossed The Line";

    } else if (priceId === PRICE_PATRICK_TATE) {
      zipFile = ZIP_PATRICK_TATE;
      title = "Before Rettendon - Patrick Tate";

    } else if (priceId === PRICE_ALLEGATION) {
      zipFile = ZIP_ALLEGATION;
      title = "When An Allegation Becomes a Death Sentence";

    } else if (priceId === PRICE_PARANORMAL) {
      zipFile = ZIP_PARANORMAL;
      title = "Paranormal Files Vol 1";

    } else if (priceId === PRICE_DETECTIVE) {
      zipFile = ZIP_DETECTIVE;
      title = "THE DETECTIVE Vol. 1";

    } else if (priceId === PRICE_DETECTIVE_VOL2) {
      zipFile = ZIP_DETECTIVE_VOL2;
      title = "THE DETECTIVE Vol. 2";

    } else if (priceId === PRICE_CRIME_PARANORMAL) {
      zipFile = ZIP_CRIME_PARANORMAL;
      title = "Crime & The Paranormal Vol. 1";

    } else if (priceId === PRICE_CRIMES_CHILDREN) {
      zipFile = ZIP_CRIMES_CHILDREN;
      title = "Crimes Against Children Vol. 1";

    } else if (priceId === PRICE_MURDER_HOMICIDE) {
      zipFile = ZIP_MURDER_HOMICIDE;
      title = "Murder & Homicide Vol. 1";

    } else if (priceId === PRICE_FORENSIC_FILES) {
      zipFile = ZIP_FORENSIC_FILES;
      title = "The Forensic Files Vol. 1";

    } else if (priceId === PRICE_FORENSIC_FILES_VOL2) {
      zipFile = ZIP_FORENSIC_FILES_VOL2;
      title = "The Forensic Files Vol. 2";

    } else if (priceId === PRICE_STRANGEST_CRIMES) {
      zipFile = ZIP_STRANGEST_CRIMES;
      title = "The Strangest Crimes — Bizarre British Cases That Left Investigators Baffled";

    } else if (priceId === PRICE_PARANORMAL_TOOLKIT) {
      zipFile = ZIP_PARANORMAL_TOOLKIT;
      title = "The Paranormal Investigator’s Toolkit";

    } else if (priceId === PRICE_ART_OF_DECEPTION) {
      zipFile = ZIP_ART_OF_DECEPTION;
      title = "The Art of Deception";

    } else if (priceId === PRICE_CONSUMED_BY_FIRE) {
      zipFile = ZIP_CONSUMED_BY_FIRE;
      title = "Consumed by Fire — The Human Combustion Mystery";

    } else if (priceId === PRICE_ELEANOR_WILLIAMS) {
      zipFile = ZIP_ELEANOR_WILLIAMS;
      title = "A Story of Lies: The Eleanor Williams Case";

    } else if (priceId === PRICE_RUSSELL_BRAND) {
      zipFile = ZIP_RUSSELL_BRAND;
      title = "Russell Brand: The Fall From Fame";

    } else if (priceId === PRICE_WORKSHOP_VOL1) {
      zipFile = ZIP_WORKSHOP_VOL1;
      title = "The Paranormal Investigator’s Workshop — Volume One";

    } else if (priceId === PRICE_WORKSHOP_VOL2) {
      zipFile = ZIP_WORKSHOP_VOL2;
      title = "The Paranormal Investigator’s Workshop — Volume Two";

    } else if (priceId === PRICE_HAUNTED_PLACES) {
      zipFile = ZIP_HAUNTED_PLACES;
      title = "The Haunted Places";

    } else if (priceId === PRICE_BAGBY) {
      zipFile = ZIP_BAGBY;
      title = "Bagby: A Case Across Two Borders";

    } else {
      return jsonResponse(
        {
          ok: false,
          error: "This payment does not match a recognised audiobook."
        },
        402
      );
    }

    const { data, error } = await supabase.storage
      .from("audiobooks")
      .createSignedUrl(zipFile, 3600, {
        download: zipFile
      });

    if (error || !data?.signedUrl) {
      console.error("Signed URL creation failed:", error);

      throw new Error(
        "Unable to create secure audiobook download link."
      );
    }

    return jsonResponse({
      ok: true,
      title,
      download: {
        name: zipFile,
        url: data.signedUrl
      }
    });

  } catch (error) {
    console.error("Audiobook delivery error:", error);

    return jsonResponse(
      {
        ok: false,
        error:
          "Something went wrong while preparing your audiobook. Please contact Dark Case Audio support."
      },
      500
    );
  }
});
