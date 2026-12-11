const express = require("express");
const path = require("path");
const { execFile } = require("child_process");

const app = express();
const PORT = process.env.PORT || 3000;
const COBOL_BIN = path.join(__dirname, "backend", "sneaker_order");

app.use(express.json());
app.use(express.static(path.join(__dirname, "public")));

let products = [
  { id: "TAPSILOG", brand: "Classic Beef", name: "Tapsilog", priceCents: 13500, stock: 15 },
  { id: "TOCILOG", brand: "Sweet Pork", name: "Tocilog", priceCents: 12500, stock: 18 },
  { id: "LONGSILOG", brand: "Garlic Sausage", name: "Longsilog", priceCents: 12000, stock: 20 },
  { id: "BANGSILOG", brand: "Crispy Fish", name: "Bangsilog", priceCents: 13000, stock: 12 },
  { id: "HOTSILOG", brand: "Classic Frank", name: "Hotsilog", priceCents: 10500, stock: 25 },
  { id: "SPAMSILOG", brand: "Savory Ham", name: "Spamsilog", priceCents: 14500, stock: 14 }
];

function parseCobolOutput(rawText) {
  const map = {};
  String(rawText || "")
    .trim()
    .split("|")
    .forEach((part) => {
      const idx = part.indexOf("=");
      if (idx > -1) {
        const key = part.slice(0, idx).trim().toUpperCase();
        const val = part.slice(idx + 1).trim();
        map[key] = val;
      }
    });
  return map;
}

app.get("/api/products", (req, res) => {
  res.json({ products });
});

app.post("/api/order", (req, res) => {
  const rawId = String(req.body.productId || "").trim().toUpperCase();
  const quantity = Number(req.body.quantity);
  const applyPromo = Boolean(req.body.applyPromo ?? req.body.bundlePromo);

  const product = products.find(
    (p) => String(p.id).toUpperCase() === rawId || String(p.name).toUpperCase() === rawId
  );

  if (!product) {
    return res.status(404).json({ error: "Selected silog item not found." });
  }

  if (!Number.isInteger(quantity) || quantity < 1) {
    return res.status(400).json({ error: "Quantity must be at least 1." });
  }

  const promoFlag = applyPromo ? "Y" : "N";
  const argString = `${product.name}|${product.priceCents}|${product.stock}|${quantity}|${promoFlag}`;

  execFile(COBOL_BIN, [argString], { timeout: 5000 }, (err, stdout, stderr) => {
    const cobolRaw = String(stdout || "").trim() || String(stderr || "").trim();

    if (err && !cobolRaw) {
      return res.status(500).json({
        error: "Failed to execute GnuCOBOL binary. Run `npm run build` first.",
        details: err.message
      });
    }

    const kv = parseCobolOutput(cobolRaw);

    if (kv.STATUS === "ERR" || kv.STATUS === "ERROR") {
      return res.status(400).json({
        error: kv.MESSAGE || "Order rejected by COBOL.",
        cobolRaw
      });
    }

    const subtotalCents = Number(kv.SUBTOTAL_CENTS ?? product.priceCents * quantity);
    const discountCents = Number(kv.DISCOUNT_CENTS ?? 0);
    const totalCents = Number(kv.TOTAL_CENTS ?? subtotalCents - discountCents);
    const stockLeft = Number(kv.STOCK_LEFT ?? Math.max(0, product.stock - quantity));
    const qtyOut = Number(kv.QTY ?? quantity);

    product.stock = stockLeft;

    return res.json({
      order: {
        item: kv.ITEM || product.name,
        quantity: qtyOut,
        unitPriceCents: product.priceCents,
        subtotalCents,
        discountCents,
        totalCents,
        stockLeft
      },
      cobolRaw,
      products
    });
  });
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`SilogVault server running at http://127.0.0.1:${PORT}`);
});
