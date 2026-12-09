import { App as CapApp } from '@capacitor/app';

CapApp.addListener('appUrlOpen', (event) => {
  console.log('deep link', event.url);
});

export default function App() {
  return <main>Fixture</main>;
}
