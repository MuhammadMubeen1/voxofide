// const functions = require("firebase-functions");
// const stripe = require("stripe")(process.env.STRIPE_SECRET_KEY);

// exports.createSubscription = functions.https.onRequest(async (req, res) => {
//   // Set CORS headers
//   res.set("Access-Control-Allow-Origin", "*");
//   res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
//   res.set("Access-Control-Allow-Headers", "Content-Type");

//   // Handle preflight OPTIONS request
//   if (req.method === "OPTIONS") {
//     return res.status(204).send("");
//   }

//   // Only allow POST requests
//   if (req.method !== "POST") {
//     return res.status(405).send({error: "Method not allowed"});
//   }

//   try {
//     const {email, priceId, name, paymentMethodId} = req.body;

//     // Validate the request body
//     if (!email || !priceId || !paymentMethodId) {
//       return res.status(400).send({error: "Missing email, priceId, or paymentMethodId"});
//     }

//     // Check if customer exists in Stripe
//     const customers = await stripe.customers.list({email, limit: 1});
//     let customer = customers.data.length ? customers.data[0] : null;

//     if (!customer) {
//       // Create a new customer if not found
//       customer = await stripe.customers.create({
//         email,
//         name: name || email, // Use email if name not provided
//       });
//     }

//     // Attach the payment method to the customer
//     await stripe.paymentMethods.attach(paymentMethodId, {
//       customer: customer.id,
//     });

//     // Set as default payment method
//     await stripe.customers.update(customer.id, {
//       invoice_settings: {default_payment_method: paymentMethodId},
//     });

//     // Create the subscription
//     const subscription = await stripe.subscriptions.create({
//       customer: customer.id,
//       items: [{price: priceId}],
//       automatic_tax: {enabled: true},
//       expand: ["latest_invoice.payment_intent"],
//     });

//     // Get the PaymentIntent (it might be null if payment succeeded)
//     const paymentIntent = subscription.latest_invoice.payment_intent;

//     // FIX: Check if paymentIntent exists before accessing client_secret
//     const clientSecret = paymentIntent ? paymentIntent.client_secret : null;

//     // Determine subscription status
//     let status = "active";
//     if (paymentIntent) {
//       status = paymentIntent.status === "requires_action" ? "requires_action" : "active";
//     }

//     // Respond with subscription details
//     return res.status(200).send({
//       message: "Subscription created successfully.",
//       status: status,
//       clientSecret: clientSecret, // Can be null if payment already succeeded
//       subscriptionId: subscription.id,
//       customerId: customer.id,
//       subscriptionStatus: subscription.status,
//       invoiceId: subscription.latest_invoice.id,
//       currentPeriodEnd: subscription.current_period_end,
//       // Include the entire paymentIntent only if it exists
//       ...(paymentIntent && {paymentIntent: {
//         id: paymentIntent.id,
//         status: paymentIntent.status,
//         clientSecret: paymentIntent.client_secret,
//       }}),
//     });
//   } catch (error) {
//     console.error("Error creating subscription:", error);

//     // Handle specific Stripe errors
//     if (error.type === "StripeCardError") {
//       return res.status(400).send({
//         error: "Payment failed",
//         message: error.message,
//       });
//     }

//     // More detailed error logging
//     console.error("Error stack:", error.stack);
//     console.error("Error type:", error.type);
//     console.error("Error code:", error.code);
//     console.error("Error param:", error.param);

//     return res.status(500).send({
//       error: "Internal server error",
//       message: error.message,
//       // Only include details in development
//       ...(process.env.NODE_ENV === "development" && {
//         stack: error.stack,
//         type: error.type,
//         code: error.code,
//         param: error.param,
//       }),
//     });
//   }
// });


const functions = require("firebase-functions");
const admin = require("firebase-admin");
const stripe = require("stripe")(process.env.STRIPE_SECRET_KEY);

// Initialize Firebase Admin SDK
admin.initializeApp();

exports.SubscriptionWebhook = functions.https.onRequest(async (req, res) => {
  const sig = req.headers["stripe-signature"];
  const endpointSecret = process.env.STRIPE_WEBHOOK_SECRET;

  let event;
  try {
    event = stripe.webhooks.constructEvent(req.rawBody, sig, endpointSecret);
    console.log("Received event:", JSON.stringify(event, null, 2));
  } catch (err) {
    console.error("Webhook error:", err.message);
    return res.status(400).send(`Webhook error: ${err.message}`);
  }

  console.log(`Received event type: ${event.type}`);

  try {
    // Handle the 'customer.subscription.created' event (for new subscriptions)
    if (event.type === "customer.subscription.created") {
      const subscription = event.data.object;
      const productId = subscription.items.data[0].price.product;

      if (productId !== "prod_R4VD6F5GUwHXu9") {
        console.log(`Product ID ${productId} does not match required product. Skipping action.`);
        return res.status(200).send("Product ID does not match.");
      }

      const customerId = subscription.customer;
      const customer = await stripe.customers.retrieve(customerId);
      const customerEmail = customer.email;

      console.log(`Processing new subscription for customer email: ${customerEmail}`);

      // Find the user in Firestore by email
      const usersRef = admin.firestore().collection("RegisterUsers");
      const snapshot = await usersRef.where("email", "==", customerEmail).get();

      if (snapshot.empty) {
        console.log(`No matching user found for email: ${customerEmail}`);
        return res.status(404).send("No matching user found.");
      }

      const updatePromises = [];
      snapshot.forEach((doc) => {
        // Update user to 'paid' status and set counter to '1'
        const updatePromise = usersRef.doc(doc.id).update({
          subscription: "paid",
          counter: "1", // Set counter to 1 for new subscription
        });
        updatePromises.push(updatePromise);
      });

      await Promise.all(updatePromises);
      console.log(`Successfully marked subscription as paid for customer email: ${customerEmail}`);

      // Removed email sending - logging only.
      console.log("(Email notification removed)");
    }

    // Handle the 'customer.subscription.updated' event (for updated subscriptions)
    if (event.type === "customer.subscription.updated") {
      const subscription = event.data.object;
      const productId = subscription.items.data[0].price.product;


      if (productId !== "prod_R4VD6F5GUwHXu9") {
        console.log(`Product ID ${productId} does not match required product. Skipping action.`);
        return res.status(200).send("Product ID does not match.");
      }

      const customerId = subscription.customer;
      const customer = await stripe.customers.retrieve(customerId);
      const customerEmail = customer.email;

      console.log(`Processing subscription update for customer email: ${customerEmail}`);

      const subscriptions = await stripe.subscriptions.list({
        customer: customerId,
      });

      let anyActive = false;
      subscriptions.data.forEach((sub) => {
        if (sub.status === "active") {
          anyActive = true;
        }
      });

      const usersRef = admin.firestore().collection("RegisterUsers");
      const snapshot = await usersRef.where("email", "==", customerEmail).get();

      if (snapshot.empty) {
        console.log(`No matching user found for email: ${customerEmail}`);
        return res.status(404).send("No matching user found.");
      }

      const updatePromises = [];
      snapshot.forEach((doc) => {
        let subscriptionStatus;
        let counter;

        if (anyActive) {
          subscriptionStatus = "paid";
          counter = "1";
          console.log(`At least one active subscription found. Setting subscription to paid for ${customerEmail}`);
        } else {
          subscriptionStatus = "unpaid";
          counter = "0";
          console.log(`No active subscription found. Setting subscription to unpaid for ${customerEmail}`);
        }

        const updatePromise = usersRef.doc(doc.id).update({
          subscription: subscriptionStatus,
          counter: counter,
        });
        updatePromises.push(updatePromise);
      });

      await Promise.all(updatePromises);
      console.log(`Successfully updated subscription status for customer email: ${customerEmail}`);
    }

    // Handle the 'invoice.payment_succeeded' event to mark new subscriptions as paid
    if (event.type === "invoice.payment_succeeded") {
      const invoice = event.data.object;
      const productId = invoice.lines.data[0].price.product;

      if (productId !== "prod_R4VD6F5GUwHXu9") {
        console.log(`Product ID ${productId} does not match required product. Skipping action.`);
        return res.status(200).send("Product ID does not match.");
      }

      const customerId = invoice.customer;
      const customer = await stripe.customers.retrieve(customerId);
      const customerEmail = customer.email;

      console.log(`Processing payment succeeded for customer email: ${customerEmail}`);

      // Find the user in Firestore by email
      const usersRef = admin.firestore().collection("RegisterUsers");
      const snapshot = await usersRef.where("email", "==", customerEmail).get();

      if (snapshot.empty) {
        console.log(`No matching user found for email: ${customerEmail}`);
        return res.status(404).send("No matching user found.");
      }

      const updatePromises = [];
      snapshot.forEach((doc) => {
        // Update user to 'paid' status and set counter to '1'
        const updatePromise = usersRef.doc(doc.id).update({
          subscription: "paid",
          counter: "1", // Set counter to 1 for new subscription
        });
        updatePromises.push(updatePromise);
      });

      await Promise.all(updatePromises);
      console.log(`Successfully marked subscription as paid for customer email: ${customerEmail}`);

      // Removed email sending - logging only.
      console.log("(Email notification removed)");
    }

    res.json({received: true});
  } catch (error) {
    console.error(`Error processing subscription update: ${error.message}`);
    res.status(500).send(`Error processing subscription update: ${error.message}`);
  }
});
