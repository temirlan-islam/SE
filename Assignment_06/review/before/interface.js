"use strict";

const itemInput = document.getElementById("item");
const quantityInput = document.getElementById("quantity");
const catalogBody = document.getElementById("catalog");
const codeList = document.getElementById("codes");
const resultBox = document.getElementById("result");
const message = document.getElementById("message");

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

document.getElementById("request").addEventListener("submit", event => {
  event.preventDefault();
  const outcome = checkStock(itemInput.value, quantityInput.value);
  resultBox.dataset.kind = outcome.kind;
  message.textContent = outcome.message;
});
