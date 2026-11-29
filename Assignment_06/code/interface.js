"use strict";

const itemInput = document.getElementById("item");
const quantityInput = document.getElementById("quantity");
const catalogBody = document.getElementById("catalog");
const codeList = document.getElementById("codes");
const resultBox = document.getElementById("result");
const message = document.getElementById("message");
const form = document.getElementById("request");

for (const item of equipment) {
  const row = catalogBody.insertRow();
  for (const value of [item.code, item.name, item.onHand ?? "Pending"]) {
    row.insertCell().textContent = String(value);
  }
  const option = document.createElement("option");
  option.value = item.code;
  option.textContent = item.name;
  codeList.append(option);
}

form.addEventListener("submit", event => {
  event.preventDefault();
  const outcome = checkStock(itemInput.value, quantityInput.value);
  resultBox.dataset.kind = outcome.kind;
  message.textContent = outcome.message;
});

form.addEventListener("input", () => {
  if (resultBox.dataset.kind === "waiting") return;
  resultBox.dataset.kind = "waiting";
  message.textContent = "Request changed. Check stock again.";
});

message.textContent = "Enter a request to see the result.";
form.querySelector("button").disabled = false;
