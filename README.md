# Birthday Book

A first-draft birthday list app built with Vite, TypeScript, and Capacitor.

## Run locally

```sh
npm install
npm run dev
```

Create a production build with `npm run build`.

## GitHub Pages

The workflow in `.github/workflows/pages.yml` builds and deploys the app when
changes are pushed to `main`. In the repository settings, set **Pages → Build
and deployment → Source** to **GitHub Actions**. The workflow publishes the
app, not anyone's birthday data.

## Prototype scope

- Birthday records include first name, last name, day, month, year, and group.
- Records are saved in the current browser's local storage.
- Lists or selected birthdays can be shared as text and imported by another
  Birthday Book user; JSON backup and import are also available.
- Browser notifications can be enabled for the selected time while the app is
  open.
- The home-screen card is a visual preview, not an installed iOS widget.

Data is not uploaded or synchronized between devices. A shared database with
user accounts and access controls is needed for central storage and online
lists. A native iOS widget and reliable background notifications also require
native iOS work (including an App Group and local notification scheduling).
