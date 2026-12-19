# Deploy and Host Magento on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/new/template/magento?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=magento)

[Magento Open Source](https://github.com/magento/magento2) is the e-commerce platform for stores that have outgrown simpler carts: multiple storefronts, complex catalogs, and full control of the code. This template builds it from [Mage-OS](https://mage-os.org) 4.2.0 ([source](https://github.com/mage-os/mageos-magento2)), the community distribution of Magento Open Source: the same Magento 2.4.9 base with Adobe's security patches ported, installed without Adobe access keys. The slow parts are already done, so a deploy takes minutes rather than an afternoon.

## About Hosting Magento

Three services: **Magento** (Apache and PHP 8.4), **MariaDB**, and **OpenSearch**, which Magento requires for its catalog search.

- **Compiled in advance.** Magento's code generation and static assets take many minutes and several GB of memory. They are built into the image, so your deploy only has to install the database.
- **No open installer.** The store is installed before the public port opens, with a generated admin password and a private admin path.
- **Cron included.** Indexers, order emails and scheduled tasks need Magento's cron, which is the step many hand-built installs miss. It runs inside the Magento service.
- **Your images survive redeploys.** Uploaded media and the encryption key are on a volume.
- **Upgrades run themselves.** When a new image has a newer version, the database upgrade runs on boot.

## Common Use Cases

- An online store with a large or complex catalog
- Several storefronts, languages or currencies from one admin
- A staging copy of a store, or a sandbox for developing Magento extensions

## Dependencies for Magento Hosting

- Nothing external to start. For real orders, you'll want an SMTP provider for email and a payment provider account.

### Deployment Dependencies

- [Mage-OS](https://mage-os.org) and [its source on GitHub](https://github.com/mage-os/mageos-magento2)
- [Magento Open Source on GitHub](https://github.com/magento/magento2)
- [Adobe Commerce documentation](https://experienceleague.adobe.com/en/docs/commerce)

### Implementation Details

**First steps**

1. In the Magento service's Variables, open `MAGENTO_ADMIN_URL` and sign in as `admin` with `MAGENTO_ADMIN_PASSWORD`.
2. Under Stores > Configuration, set your store name, currency and email addresses.
3. Add products under Catalog. A new store has an empty catalog; the home page stays bare until you add content. A new product takes a couple of minutes to show up in search and become purchasable, because the indexers run on cron.

**Memory.** Allow at least 4 GB in total for a real store. It runs on smaller plans, tested with 0.5 GB per service and 200 products, but it will be slow, and first boot can take several minutes. Under 2 GB, cron tasks run one after another instead of in parallel, so they don't get killed for lack of memory.

**Included from Mage-OS.** Page Builder, multi-source inventory and reCAPTCHA (off until you add keys under Stores > Configuration > Security), which Adobe keeps behind marketplace keys, plus Mage-OS's own add-ons such as the M137 admin theme. Its AI assistant and other AI features stay off until you configure a provider.

**Admin two-factor sign-in is switched off.** It emails a setup link at the first sign-in, and a new store has no email set up, so the admin would be locked out. The admin is protected by a generated password, a private path and Magento's login lockout. To use it, set up email, then build your own image from this template's repository without the `module:disable` line in the Dockerfile.

**Deployed before December 19, 2026?** Your store runs PHP 8.4.28, which has two critical flaws in PHP's Apache module (CVE-2026-151113 and CVE-2026-150630, fixed in 8.4.29). Magento's error pages use the affected path, so update soon. A Railway deploy keeps its image, so move it yourself: in the Magento service's Settings, set the source image to `ghcr.io/two-workspaces/magento-store:014e4d5` and deploy. Products, customers and orders stay.

**Deployed before December 17, 2026?** Your store also runs stock Magento 2.4.9, which lacks Adobe's security fixes since May, including CVE-2026-75650 ("StyleSmuggler"), exploited since September 4, 2026. Back up the MariaDB volume first, then move to the same image. On boot it upgrades the database to Mage-OS (a few minutes; products, customers and orders stay). Mage-OS advises treating a store that was online during the attacks as possibly compromised: see its [remediation steps](https://github.com/mage-os/mageos-magento2/releases/tag/3.5.0).

**Language.** Static assets are built for `en_US` in the Luma, Blank and both admin themes. Another language or a custom theme means adding it to the Dockerfile and building your own image.

**Custom domain.** Add it to the Magento service and update `MAGENTO_BASE_URL`.

**Licence.** Magento Open Source and Mage-OS are OSL-3.0. Magento is a trademark of Adobe; neither Mage-OS nor this template is affiliated with Adobe.

## Why Deploy Magento on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Magento on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
