const SUBSCRIBE_API_URL = "https://your-api-id.execute-api.region.amazonaws.com/subscribe";
const CREATE_EVENT_API_URL = "https://your-api-id.execute-api.region.amazonaws.com/create-event";

// Subscribe Function
async function subscribe() {
    const email = document.getElementById("email").value;

    const response = await fetch(SUBSCRIBE_API_URL, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email })
    });

    const data = await response.json();
    document.getElementById("subMsg").innerText = data.message || "Subscribed!";
}

// Create Event Function
async function createEvent() {
    const title = document.getElementById("title").value;
    const description = document.getElementById("description").value;
    const date = document.getElementById("date").value;

    const response = await fetch(CREATE_EVENT_API_URL, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ title, description, date })
    });

    const data = await response.json();
    document.getElementById("eventMsg").innerText = data.message || "Event created!";

    loadEvents();
}

// Load Events from local JSON (or S3 later)
async function loadEvents() {
    const response = await fetch("event.json");
    const events = await response.json();

    const container = document.getElementById("events");
    container.innerHTML = "";

    events.forEach(event => {
        const div = document.createElement("div");
        div.className = "event-card";

        div.innerHTML = `
            <h3>${event.title}</h3>
            <p>${event.description}</p>
            <small>${event.date}</small>
        `;

        container.appendChild(div);
    });
}

// Load events on page load
window.onload = loadEvents;
