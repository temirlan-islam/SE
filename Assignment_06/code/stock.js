"use strict";

const equipment = [
  { code: "CAM", name: "Camera kit", onHand: 8 },
  { code: "MIC", name: "Wireless microphone", onHand: 3 },
  { code: "TRI", name: "Tripod", onHand: 0 },
  { code: "LGT", name: "LED light panel", onHand: null }
];

function validateRequest(itemText, quantityText, catalog) {
  const token = itemText.replace(/^ +| +$/g, "");
  const item = /^[A-Za-z]{3}$/.test(token)
    ? catalog.find(entry => entry.code === token.toUpperCase())
    : undefined;
  if (!item) {
    return { kind: "invalid", message: "Enter a listed item code." };
  }
  const digits = quantityText.replace(/^ +| +$/g, "");
  if (!/^[1-9][0-9]?$/.test(digits)) {
    return { kind: "invalid", message: "Enter a whole number from 1 to 99." };
  }
  return { kind: "valid", item, units: Number(digits) };
}

function checkStock(itemText, quantityText, catalog = equipment) {
  const request = validateRequest(itemText, quantityText, catalog);
  if (request.kind !== "valid") return request;
  const count = request.item.onHand;
  if (!Number.isSafeInteger(count) || count < 0) {
    return { kind: "unknown", message: "Stock unavailable. Check with the desk." };
  }
  const remaining = count - request.units;
  if (remaining < 0) {
    return { kind: "short", message: "Short by " + Math.abs(remaining) + "." };
  }
  return { kind: "available", message: "Available. " + remaining + " left." };
}
