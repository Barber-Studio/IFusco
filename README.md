# Barberia Ifusco — versione grafica e listino aggiornati

Questa versione parte dal progetto **Tranne il Lunedì** e mantiene la struttura funzionale esistente: prenotazioni, profili, agenda amministratore, gestionale, notifiche, ferie/chiusure, blocchi orari, aperture straordinarie e PWA.

## Modifiche incluse
- Nuovo marchio **Barberia Ifusco**, ricavato dal logo presente nel listino PDF.
- Nuova palette nero/marrone caldo e oro, font Oswald + Playfair Display.
- Menu riorganizzato in tre sezioni: Taglio & Capelli, Barba & Cura, Servizi Tecnici.
- Listino aggiornato con i prezzi del PDF.
- Aggiunta l'opzione extra “Trattamento specifico” (+5 €) selezionabile in aggiunta al servizio.
- Aggiornati i prezzi lato database per prenotazioni online e inserimenti manuali.
- Aggiornate icone PWA, manifest e cache del service worker.

## Listino applicato
| Categoria | Servizio | Prezzo |
|---|---|---:|
| Taglio & capelli | Shampoo + Taglio | 18 € |
| | Shampoo + Taglio + Barba | 23 € |
| | Taglio | 15 € |
| | Taglio Baby (0–10) | 10 € |
| | Shampoo | 8 € |
| Barba & cura | Barba | 7 € |
| | Barba / Panno | 10 € |
| | Barba / Vapozono | 12 € |
| | Barba / Deluxe | 15 € |
| Servizi tecnici | Colore | 15 € |
| | Colore barba | 6 € |
| | Trattamento specifico (extra) | +5 € |

Il trattamento specifico viene aggiunto al prezzo del servizio selezionato. Può anche essere prenotato da solo come voce da 5 €.

## Pubblicazione su GitHub
1. Estrai lo ZIP.
2. Carica **tutto il contenuto** della cartella `Tranne-Il-Lunedi-main` nella radice del repository GitHub, sostituendo i file precedenti.
3. Mantieni la struttura `assets/`, `onesignal/` e `supabase/functions/`.
4. Attendi il deploy del sito.
5. Su iPhone/iPad rimuovi la vecchia PWA dalla schermata Home e riapri il sito; se necessario cancella i dati del sito per forzare il nuovo logo e la nuova cache.

## Aggiornamento Supabase
### Database già aggiornato alla versione V35
Esegui nel Supabase SQL Editor **solo**:
- `supabase-v40-listino-barberia-ifusco.sql`

### Nuova installazione da zero
Esegui i file SQL inclusi nell'ordine seguente:
1. `supabase-v4.sql`
2. `supabase-v6-accesso.sql`
3. `supabase-v9-finale-pin.sql`
4. `supabase-v11-admin-profile.sql`
5. `supabase-v13-ferie-blocchi.sql`
6. `supabase-v16-prenotazioni-manuali.sql`
7. `supabase-v26-notifiche.sql`
8. `supabase-v27-backend-notifiche.sql`
9. `supabase-v29-caselle-aggiusta-vari.sql`
10. `supabase-v31-slot-singoli.sql`
11. `supabase-v33-gestionale.sql`
12. `supabase-v34-numeri-bloccati.sql`
13. `supabase-v34-v35-completo.sql`
14. `supabase-v35-aperture-straordinarie.sql`
15. `supabase-v40-listino-barberia-ifusco.sql`

Non eseguire nuovamente le migrazioni storiche su un database già operativo: usa la sola V40.

## Nota importante sulle funzioni Supabase preesistenti
Nel progetto originale alcune funzioni chiamate dall'app non sono incluse nei file SQL presenti nello ZIP: `change_booking_time`, `get_day_cut_availability` e `get_my_bookings`. Sono dipendenze già attese dall'applicazione/database precedente e questa consegna non le elimina né ne inventa una nuova implementazione. Prima di una nuova installazione da zero, verifica che queste funzioni siano già presenti nel progetto Supabase o recupera le rispettive migrazioni dal repository/database precedente.

La configurazione Supabase esistente è stata mantenuta. Le credenziali/chiavi e le impostazioni OneSignal continuano a essere quelle già presenti nel progetto originale.
