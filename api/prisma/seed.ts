// Sample data: 3 merchants, 60 kitchen products and the PRD's offers A, B and C.
// Safe to run again: it puts prices, stock and stock times back to the start
// and leaves quotes and orders alone.
import { createHash } from "node:crypto";
import { prisma } from "../src/db.ts";

/** The same key always gives the same id, so a second run updates and never duplicates. */
function id(key: string) {
  const h = createHash("sha256").update(key).digest("hex");
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-5${h.slice(13, 16)}-8${h.slice(17, 20)}-${h.slice(20, 32)}`;
}

const rupees = (amount: number) => BigInt(Math.round(amount * 100));
const minutesAgo = (minutes: number) => new Date(Date.now() - minutes * 60_000);

// Delivery areas, days and charges give the PRD's landed costs: 3,499, 3,448 and 3,498.
const merchants = [
  { key: "sahyadri", name: "Sahyadri Home Store", pinCode: "411004", reliability: 86, days: 2, charge: 79, freeFrom: 999 },
  { key: "deccan", name: "Deccan Appliances", pinCode: "411030", reliability: 88, days: 6, charge: 149, freeFrom: null },
  { key: "mula", name: "Mula Electricals", pinCode: "411027", reliability: 90, days: 3, charge: 99, freeFrom: null },
] as const;

type Attributes = Record<string, number | string>;
type ProductRow = [brand: string, model: string, title: string, variant: string, price: number, attributes: Attributes, description: string];

const units: Record<string, string> = { power_w: "W", capacity_l: "L" };

const categories: { slug: string; name: string; products: ProductRow[] }[] = [
  {
    slug: "mixer_grinder", name: "Mixer grinders", products: [
      ["Vayu", "MG-750", "Vayu 750 W Mixer Grinder", "Red 3 jar", 3499, { power_w: 750, jars: 3 }, "Three steel jars for wet grinding, dry spices and chutney. 2 year warranty."],
      ["Vayu", "MG-500", "Vayu 500 W Mixer Grinder", "White 3 jar", 2399, { power_w: 500, jars: 3 }, "Compact mixer for daily chutneys and masala in a small kitchen."],
      ["Agni", "TurboMix 1000", "Agni TurboMix 1000 W Mixer Grinder", "Black 4 jar", 5999, { power_w: 1000, jars: 4 }, "Heavy duty motor for idli batter and hard spices such as turmeric."],
      ["Surya", "SM-600", "Surya 600 W Mixer Grinder", "Blue 3 jar", 2799, { power_w: 600, jars: 3 }, "Steady everyday mixer with overload protection."],
      ["Nilgiri", "Quiet 750", "Nilgiri Quiet 750 W Mixer Grinder", "Grey 3 jar", 4499, { power_w: 750, jars: 3 }, "Padded body for less noise. Good for flats and early mornings."],
      ["Surya", "SM-750J", "Surya 750 W Juicer Mixer Grinder", "White 4 jar", 4199, { power_w: 750, jars: 4 }, "Includes a juicer jar with a fruit filter."],
    ],
  },
  {
    slug: "kettle", name: "Kettles", products: [
      ["Tapi", "KET-15", "Tapi Steel Kettle 1.5 L", "Steel", 899, { capacity_l: 1.5, power_w: 1500 }, "Boils water for tea in a few minutes. Switches off by itself."],
      ["Tapi", "KET-18", "Tapi Steel Kettle 1.8 L", "Steel", 1099, { capacity_l: 1.8, power_w: 1500 }, "Larger kettle for a family."],
      ["Kaveri", "Glass 17", "Kaveri Glass Kettle 1.7 L", "Clear", 1599, { capacity_l: 1.7, power_w: 2000 }, "See-through body with a blue light while heating."],
      ["Agni", "Travel 05", "Agni Travel Kettle 0.5 L", "White", 799, { capacity_l: 0.5, power_w: 600 }, "Small kettle for hostels, hotels and train journeys."],
      ["Nilgiri", "Temp 12", "Nilgiri Temperature Control Kettle 1.2 L", "Black", 2499, { capacity_l: 1.2, power_w: 1200 }, "Five temperatures for green tea, coffee and baby milk."],
      ["Surya", "MultiPot 12", "Surya Multi Cook Kettle 1.2 L", "Orange", 1299, { capacity_l: 1.2, power_w: 600 }, "Wide pot that also cooks noodles, eggs and soup."],
    ],
  },
  {
    slug: "toaster", name: "Toasters and sandwich makers", products: [
      ["Kaveri", "Pop 2", "Kaveri 2 Slice Pop-up Toaster", "White", 1299, { power_w: 750, slices: 2 }, "Six browning levels and a crumb tray."],
      ["Kaveri", "Pop 4", "Kaveri 4 Slice Pop-up Toaster", "Steel", 2799, { power_w: 1400, slices: 4 }, "Toast for the whole family at once."],
      ["Agni", "Grill 2", "Agni Sandwich Grill Maker", "Black", 1499, { power_w: 800, slices: 2 }, "Grill marks on both sides. Non-stick plates."],
      ["Surya", "Toastie", "Surya Triangle Sandwich Toaster", "Red", 1149, { power_w: 750, slices: 2 }, "Seals the filling inside two triangles."],
      ["Nilgiri", "Waffle 2", "Nilgiri Waffle Maker", "Black", 2199, { power_w: 900, slices: 2 }, "Crisp waffles for a weekend breakfast."],
      ["Vayu", "3in1", "Vayu 3 in 1 Sandwich, Grill and Waffle Maker", "Black", 2999, { power_w: 800, slices: 2 }, "Three sets of plates that lift out for washing."],
    ],
  },
  {
    slug: "induction_cooktop", name: "Induction cooktops", products: [
      ["Agni", "IC-1800", "Agni 1800 W Induction Cooktop", "Black", 2299, { power_w: 1800, burners: 1 }, "Push buttons and ready settings for milk, dosa and curry."],
      ["Agni", "IC-2100", "Agni 2100 W Induction Cooktop", "Black", 3199, { power_w: 2100, burners: 1 }, "Touch panel and fast heating."],
      ["Surya", "Slim 1600", "Surya Slim 1600 W Induction Cooktop", "Black", 1899, { power_w: 1600, burners: 1 }, "Light and thin. Easy to put away in a rented room."],
      ["Nilgiri", "Duo", "Nilgiri Double Induction Cooktop", "Black", 6999, { power_w: 3000, burners: 2 }, "Two cooking zones that work at the same time."],
      ["Tapi", "Infra 2000", "Tapi 2000 W Infrared Cooktop", "Grey", 2899, { power_w: 2000, burners: 1 }, "Works with every vessel, also clay and aluminium."],
      ["Kaveri", "IC-2000", "Kaveri 2000 W Induction Cooktop", "White", 2699, { power_w: 2000, burners: 1 }, "Child lock and a 3 hour timer."],
    ],
  },
  {
    slug: "pressure_cooker", name: "Pressure cookers", products: [
      ["Tapi", "PC-3", "Tapi Aluminium Pressure Cooker 3 L", "Outer lid", 1199, { capacity_l: 3, material: "aluminium" }, "Rice and dal for two or three people."],
      ["Tapi", "PC-5", "Tapi Aluminium Pressure Cooker 5 L", "Outer lid", 1699, { capacity_l: 5, material: "aluminium" }, "The everyday size for a family of five."],
      ["Kaveri", "Steel 5", "Kaveri Steel Pressure Cooker 5 L", "Inner lid", 2899, { capacity_l: 5, material: "steel" }, "Heavy base. Works on gas and induction."],
      ["Kaveri", "Steel 3", "Kaveri Steel Pressure Cooker 3 L", "Inner lid", 2299, { capacity_l: 3, material: "steel" }, "Works on gas and induction."],
      ["Nilgiri", "Hard 5", "Nilgiri Hard Anodised Pressure Cooker 5 L", "Black", 4200, { capacity_l: 5, material: "hard anodised" }, "Dark body that does not react with sour food."],
      ["Surya", "Auto 6", "Surya Electric Pressure Cooker 6 L", "Steel", 6499, { capacity_l: 6, power_w: 1000, material: "steel" }, "Cooks by itself with a timer. No whistles to count."],
    ],
  },
  {
    slug: "air_fryer", name: "Air fryers", products: [
      ["Vayu", "AF-4", "Vayu Air Fryer 4 L", "Black", 4999, { capacity_l: 4, power_w: 1400 }, "Crisp samosas and fries with very little oil."],
      ["Vayu", "AF-6", "Vayu Digital Air Fryer 6 L", "Black", 7499, { capacity_l: 6, power_w: 1700 }, "Eight ready settings and a window."],
      ["Nilgiri", "Crisp 45", "Nilgiri Crisp Air Fryer 4.5 L", "White", 5799, { capacity_l: 4.5, power_w: 1500 }, "Healthy snacks without deep frying."],
      ["Agni", "Mini Fry", "Agni Mini Air Fryer 2.5 L", "Red", 3499, { capacity_l: 2.5, power_w: 1000 }, "For one or two people."],
      ["Surya", "Oven Fry 12", "Surya Air Fryer Oven 12 L", "Black", 9499, { capacity_l: 12, power_w: 1800 }, "Bakes, grills and roasts a whole chicken."],
      ["Kaveri", "Twin 8", "Kaveri Twin Basket Air Fryer 8 L", "Grey", 11999, { capacity_l: 8, power_w: 2400 }, "Two baskets for two dishes at the same time."],
    ],
  },
  {
    slug: "coffee_maker", name: "Coffee makers", products: [
      ["Nilgiri", "Drip 6", "Nilgiri Drip Coffee Maker 6 Cup", "Black", 2499, { cups: 6, power_w: 600 }, "Fresh filter coffee and a plate that keeps it warm."],
      ["Nilgiri", "Espresso 15", "Nilgiri 15 Bar Espresso Machine", "Steel", 8999, { cups: 2, power_w: 1100 }, "Cappuccino at home with a milk frother."],
      ["Kaveri", "Press 600", "Kaveri French Press 600 ml", "Clear", 899, { cups: 4 }, "Needs no electricity. Steel filter."],
      ["Tapi", "Filter 200", "Tapi South Indian Coffee Filter", "Steel", 449, { cups: 4 }, "Traditional filter for strong kaapi."],
      ["Tapi", "Moka 3", "Tapi Moka Pot 3 Cup", "Silver", 1099, { cups: 3 }, "Strong coffee on the gas stove."],
      ["Agni", "Froth", "Agni Milk Frother", "Black", 699, { power_w: 10 }, "Foam for cold coffee and lassi in seconds."],
    ],
  },
  {
    slug: "hand_blender", name: "Hand blenders", products: [
      ["Surya", "HB-250", "Surya 250 W Hand Blender", "White", 999, { power_w: 250 }, "Whips lassi and smooth soups in the pan."],
      ["Surya", "HB-400", "Surya 400 W Hand Blender with Chopper", "Black", 1899, { power_w: 400 }, "With a chopper bowl for onions and nuts."],
      ["Vayu", "Whisk 300", "Vayu 300 W Hand Mixer", "White", 1599, { power_w: 300 }, "Two beaters for cake batter and cream."],
      ["Agni", "Stick 600", "Agni 600 W Steel Hand Blender", "Steel", 2499, { power_w: 600 }, "Steel rod for hot dal and soup."],
      ["Kaveri", "Mini Chop", "Kaveri Mini Electric Chopper", "Green", 1299, { power_w: 250, capacity_l: 0.5 }, "Chops garlic, ginger and chillies without tears."],
      ["Tapi", "Pull Chop", "Tapi Pull String Chopper", "Green", 349, { capacity_l: 0.65 }, "Works by hand. No plug needed."],
    ],
  },
  {
    slug: "rice_cooker", name: "Rice cookers", products: [
      ["Kaveri", "RC-18", "Kaveri Electric Rice Cooker 1.8 L", "White", 2199, { capacity_l: 1.8, power_w: 700 }, "Keeps rice warm until dinner."],
      ["Kaveri", "RC-10", "Kaveri Electric Rice Cooker 1 L", "White", 1699, { capacity_l: 1, power_w: 400 }, "For one or two people."],
      ["Surya", "RC-28", "Surya Electric Rice Cooker 2.8 L", "Red", 3299, { capacity_l: 2.8, power_w: 1000 }, "Two bowls and a steaming plate for idli."],
      ["Nilgiri", "Smart Rice", "Nilgiri Digital Rice Cooker 1.5 L", "Black", 4299, { capacity_l: 1.5, power_w: 860 }, "Settings for biryani, khichdi and porridge."],
      ["Tapi", "Steam 9", "Tapi 3 Level Food Steamer 9 L", "Clear", 2599, { capacity_l: 9, power_w: 800 }, "Steams momos, dhokla and vegetables."],
      ["Agni", "Egg 7", "Agni Egg Boiler 7 Eggs", "Yellow", 599, { power_w: 350 }, "Soft or hard eggs. Switches off by itself."],
    ],
  },
  {
    slug: "wet_grinder", name: "Wet grinders", products: [
      ["Kaveri", "WG-2", "Kaveri Table Top Wet Grinder 2 L", "White", 4799, { capacity_l: 2, power_w: 150 }, "Stone grinding for soft idli and dosa batter."],
      ["Kaveri", "WG-3", "Kaveri Tilting Wet Grinder 3 L", "Red", 6999, { capacity_l: 3, power_w: 200 }, "Tilts to pour out the batter."],
      ["Surya", "WG-125", "Surya Compact Wet Grinder 1.25 L", "Blue", 3699, { capacity_l: 1.25, power_w: 150 }, "Fits on a small kitchen counter."],
      ["Nilgiri", "WG-2A", "Nilgiri Wet Grinder with Atta Kneader 2 L", "Grey", 5899, { capacity_l: 2, power_w: 150 }, "Also kneads dough and scrapes coconut."],
      ["Agni", "Atta 1", "Agni Dough Maker 1 kg", "White", 3999, { power_w: 500 }, "Kneads chapati dough in a few minutes."],
      ["Tapi", "Spice 200", "Tapi Spice and Coffee Grinder", "Black", 1199, { power_w: 200 }, "Dry grinder for masala, pepper and coffee beans."],
    ],
  },
];

async function seed() {
  // Offers that must match the PRD exactly: [merchant, sku, product, variant, price, mrp, stock, age of stock in minutes].
  const vayu = "Vayu MG-750";
  const caseStudy = [
    ["sahyadri", "VAYU-750-R3", vayu, "Red 3 jar", 3499, 4295, 12, 12], // offer A
    ["deccan", "DEC-VY750-RED", vayu, "Red 3 jar", 3299, 4295, 7, 120], // offer B
    // Offer C is "3 days old". 70 hours, because offers disappear from search after 72.
    ["mula", "MULA-MG750-R", vayu, "Red 3 jar", 3399, 4295, 5, 70 * 60],
    ["sahyadri", "VAYU-750-B3", vayu, "Black 3 jar", 3499, 4295, 0, 12],
    ["sahyadri", "KET-15L", "Tapi KET-15", "Steel", 899, 1199, 8, 12], // rejected row in the sample CSV
  ] as const;

  await prisma.$transaction(async (tx) => {
    for (const m of merchants) {
      const organization = { name: m.name };
      await tx.organization.upsert({ where: { id: id(`org:${m.key}`) }, update: organization, create: { id: id(`org:${m.key}`), ...organization } });

      const merchant = {
        organizationId: id(`org:${m.key}`),
        legalName: m.name,
        tradeName: m.name,
        pinCode: m.pinCode,
        returnRule: "7 days, unused. Damaged items are replaced.",
        reliability: m.reliability,
        status: "active" as const,
      };
      await tx.merchant.upsert({ where: { id: id(m.key) }, update: merchant, create: { id: id(m.key), ...merchant } });

      const rule = {
        merchantId: id(m.key),
        pinFrom: "411001",
        pinTo: "411062",
        days: m.days,
        chargePaise: rupees(m.charge),
        freeFromPaise: m.freeFrom === null ? null : rupees(m.freeFrom),
      };
      await tx.deliveryRule.upsert({ where: { id: id(`rule:${m.key}`) }, update: rule, create: { id: id(`rule:${m.key}`), ...rule } });
    }

    const saveVariant = (productKey: string, name: string) =>
      tx.variant.upsert({
        where: { productId_name: { productId: id(productKey), name } },
        update: {},
        create: { id: id(`${productKey}:${name}`), productId: id(productKey), name },
      });

    const saveOffer = (merchantKey: string, sku: string, variantId: string, price: number, mrp: number, stock: number, ageMinutes: number) => {
      const offer = {
        variantId,
        pricePaise: rupees(price),
        mrpPaise: rupees(mrp),
        stock,
        stockAsOf: minutesAgo(ageMinutes),
        status: "active" as const,
      };
      return tx.offer.upsert({
        where: { merchantId_sku: { merchantId: id(merchantKey), sku } },
        update: offer,
        create: { id: id(`offer:${merchantKey}:${sku}`), merchantId: id(merchantKey), sku, ...offer },
      });
    };

    await tx.category.upsert({ where: { slug: "kitchen" }, update: {}, create: { id: id("kitchen"), slug: "kitchen", name: "Kitchen" } });

    let n = 0;
    for (const c of categories) {
      const category = { name: c.name, parentId: id("kitchen") };
      await tx.category.upsert({ where: { slug: c.slug }, update: category, create: { id: id(c.slug), slug: c.slug, ...category } });

      for (const [brand, model, title, variantName, price, attributes, description] of c.products) {
        n++;
        const key = `${brand} ${model}`;
        const product = { categoryId: id(c.slug), title, description, brand, model, gtin: key === vayu ? "8900000012345" : null };
        await tx.product.upsert({ where: { id: id(key) }, update: product, create: { id: id(key), ...product } });

        for (const [name, value] of Object.entries(attributes)) {
          const attribute = { value, unit: units[name] ?? null, source: "merchant" as const, status: "confirmed" as const };
          await tx.productAttribute.upsert({
            where: { productId_name: { productId: id(key), name } },
            update: attribute,
            create: { productId: id(key), name, ...attribute },
          });
        }

        const variant = await saveVariant(key, variantName);
        if (key === vayu) continue; // its offers come from the case study

        // Two of the three merchants sell each product, at slightly different prices.
        for (const offset of [0, 1]) {
          const m = merchants[(n + offset) % 3];
          const sku = `${brand}-${model}`.toUpperCase().replaceAll(" ", "-");
          await saveOffer(m.key, sku, variant.id, price + offset * 50, Math.round(price * 1.25), (n * 7 + offset * 5) % 25, 30 + n * 5);
        }
      }
    }

    for (const [merchantKey, sku, productKey, variantName, price, mrp, stock, age] of caseStudy) {
      const variant = await saveVariant(productKey, variantName);
      await saveOffer(merchantKey, sku, variant.id, price, mrp, stock, age);
    }
  }, { timeout: 60_000 });

  console.log(`Seeded ${await prisma.merchant.count()} merchants, ${await prisma.product.count()} products and ${await prisma.offer.count()} offers.`);
}

try {
  await seed();
} finally {
  await prisma.$disconnect();
}
