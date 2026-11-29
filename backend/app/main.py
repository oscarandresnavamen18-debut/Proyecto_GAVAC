import logging
import random
from contextlib import asynccontextmanager
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal

from fastapi import Depends, FastAPI, Response, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import func, select, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.db import SessionLocal, get_db
from app.core.security import hash_password
from app.models import (
    Animal,
    AnimalExit,
    AuditLog,
    BreedingRecord,
    CattleEvent,
    CattleGender,
    CattleStatus,
    EventType,
    ExitType,
    Farm,
    HealthRecord,
    InventoryItem,
    InventoryMovement,
    Lot,
    LotMovement,
    ProductionRecord,
    User,
    UserRole,
)
from app.routers import (
    alerts,
    animals,
    auth,
    breeding,
    dashboard,
    events,
    exits,
    farms,
    health_records,
    inventory,
    lots,
    production,
    reports,
    social_auth,
    users,
)

logger = logging.getLogger(__name__)


def _dt_from_date(d: date, hour: int = 7, minute: int = 30) -> datetime:
    return datetime(d.year, d.month, d.day, hour, minute, tzinfo=timezone.utc)


def _get_or_create_user(
    db: Session,
    email: str,
    full_name: str,
    role: UserRole,
    password: str,
    created_at: datetime,
) -> User:
    user = db.scalar(select(User).where(User.email == email.lower()))
    if user is None:
        user = User(
            email=email.lower(),
            full_name=full_name,
            hashed_password=hash_password(password),
            role=role,
            is_active=True,
            created_at=created_at,
        )
        db.add(user)
        db.flush()
    else:
        user.role = role
        user.is_active = True
    return user


def seed_one_year_cattle_data() -> None:
    db = SessionLocal()
    try:
        total_animals = db.scalar(select(func.count(Animal.id))) or 0
        if total_animals >= 15:
            return

        random.seed(2026)
        today = date.today()
        one_year_ago = today - timedelta(days=365)
        start_dt = _dt_from_date(one_year_ago, 8, 0)

        dueno = _get_or_create_user(
            db, "dueno@gavac.com", "Carlos Eduardo Restrepo (Dueño)", UserRole.DUENO, "DuenoGavac2026*", start_dt
        )
        admin = db.scalar(select(User).where(User.email == "jorgebotero190@gmail.com"))
        if admin is None:
            admin = _get_or_create_user(
                db, "admin@gavac.com", "Jorge Humberto Botero", UserRole.ADMIN, "AdminGavac2026*", start_dt
            )
        vet = _get_or_create_user(
            db, "veterinaria@gavac.com", "Dra. Laura Gómez", UserRole.VETERINARIO, "VetGavac2026*", start_dt
        )
        mayordomo = _get_or_create_user(
            db, "mayordomo@gavac.com", "Don Hernán Osorio", UserRole.MAYORDOMO, "MayorGavac2026*", start_dt
        )

        farm = db.scalar(select(Farm).order_by(Farm.id.asc()).limit(1))
        if farm is None:
            farm = Farm(
                name="Hacienda El Paraíso",
                location="Santa Rosa de Osos, Antioquia",
                owner_id=dueno.id,
                created_at=start_dt,
            )
            db.add(farm)
            db.flush()
        else:
            farm.owner_id = dueno.id
            if not farm.location:
                farm.location = "Santa Rosa de Osos, Antioquia"

        for u in (dueno, admin, vet, mayordomo):
            u.farm_id = farm.id
        db.flush()

        lots_spec = [
            ("Potrero La Ceiba - Ordeño", "Pradera Kikuyo para vacas en producción lechera", Decimal("18.50")),
            ("Potrero El Río - Cría y Levante", "Terneras y crías lactantes", Decimal("14.20")),
            ("Potrero La Loma - Novillas", "Novillas de vientre y hembras gestantes", Decimal("22.00")),
            ("Potrero El Roble - Ceba", "Machos de levante y engorde", Decimal("25.80")),
            ("Corral Hospital y Cuarentena", "Observación veterinaria y tratamientos", Decimal("2.50")),
        ]
        lots: dict[str, Lot] = {}
        for name, desc, area in lots_spec:
            lot = db.scalar(select(Lot).where(Lot.farm_id == farm.id, Lot.name == name))
            if lot is None:
                lot = Lot(
                    farm_id=farm.id,
                    name=name,
                    description=desc,
                    area_hectares=area,
                    is_active=True,
                    created_at=start_dt,
                )
                db.add(lot)
                db.flush()
            lots[name] = lot

        lot_ordeno = lots["Potrero La Ceiba - Ordeño"]
        lot_cria = lots["Potrero El Río - Cría y Levante"]
        lot_novillas = lots["Potrero La Loma - Novillas"]
        lot_ceba = lots["Potrero El Roble - Ceba"]
        lot_hospital = lots["Corral Hospital y Cuarentena"]

        items_spec = [
            ("Concentrado Lechero 18% Proteína", "ALIMENTO", "ALM-001", "KG", Decimal("400.000"), Decimal("2400.000"), Decimal("190.000")),
            ("Sal Mineralizada 8% Fósforo", "SUPLEMENTO", "SUP-002", "KG", Decimal("150.000"), Decimal("600.000"), Decimal("48.000")),
            ("Ivermectina 1% Inyectable", "MEDICAMENTO", "MED-003", "ML", Decimal("500.000"), Decimal("2000.000"), Decimal("140.000")),
            ("Oxitetraciclina LA 200mg", "MEDICAMENTO", "MED-004", "ML", Decimal("300.000"), Decimal("1000.000"), Decimal("95.000")),
            ("Vacuna Fiebre Aftosa (Dosis)", "VACUNA", "VAC-005", "DOSIS", Decimal("50.000"), Decimal("120.000"), Decimal("10.000")),
            ("Sellador de Pezones Yodado", "HIGIENE", "HIG-006", "LITROS", Decimal("15.000"), Decimal("60.000"), Decimal("4.000")),
            ("Melaza Caña Energética", "SUPLEMENTO", "SUP-007", "KG", Decimal("200.000"), Decimal("900.000"), Decimal("72.000")),
            ("Alambre de Púas Calibre 12.5", "INFRAESTRUCTURA", "INF-008", "ROLLOS", Decimal("4.000"), Decimal("12.000"), Decimal("1.000")),
        ]
        for idx_item, (name, cat, sku, unit, min_qty, in_m, out_m) in enumerate(items_spec):
            item = db.scalar(select(InventoryItem).where(InventoryItem.farm_id == farm.id, InventoryItem.sku == sku))
            if item is None:
                item = InventoryItem(
                    farm_id=farm.id,
                    name=name,
                    category=cat,
                    sku=sku,
                    unit=unit,
                    minimum_quantity=min_qty,
                    is_active=True,
                    created_at=start_dt,
                )
                db.add(item)
                db.flush()
                for m in range(12):
                    d_in = one_year_ago + timedelta(days=m * 30 + 2)
                    d_out = one_year_ago + timedelta(days=m * 30 + 18)
                    if d_in <= today:
                        db.add(
                            InventoryMovement(
                                item_id=item.id,
                                created_by=admin.id,
                                movement_type="ENTRADA",
                                quantity=in_m,
                                recorded_at=_dt_from_date(d_in, 9, 0),
                                notes=f"Compra mensual proveedor - Mes {m + 1}",
                            )
                        )
                    if d_out <= today:
                        extra = Decimal("80.000") if (idx_item in (3, 5) and m >= 9) else Decimal("0.000")
                        db.add(
                            InventoryMovement(
                                item_id=item.id,
                                created_by=mayordomo.id,
                                movement_type="SALIDA",
                                quantity=out_m + extra,
                                recorded_at=_dt_from_date(d_out, 15, 0),
                                notes=f"Consumo operativo en potreros - Mes {m + 1}",
                            )
                        )

        female_names = [
            "Lucero", "Mariposa", "Estrella", "Paloma", "Canela", "Manchas", "Princesa", "Duquesa",
            "Aurora", "Luna", "Perla", "Brisa", "Esmeralda", "Milagro", "Fortuna", "Sultana",
            "Nube", "Carmela", "Violeta", "Margarita", "Azucena", "Reina", "Dorada", "Chispa",
            "Cascabel", "Primavera", "Esperanza", "Serena", "Alegre", "Campana", "Dulcinea", "Gaviota",
        ]
        male_names = [
            "Sultán", "Toro Bravo", "Relámpago", "Titán", "Hércules", "Centella", "Apolo",
            "Sansón", "Cacique", "Trueno", "Emperador", "Goliath", "Monarca",
        ]
        dairy_breeds = ["Holstein", "Jersey", "Gyrolando", "Normando", "Pardo Suizo"]
        beef_breeds = ["Brahman", "Angus", "Brangus", "Simmental"]
        colors = ["Blanco y Negro", "Bayo", "Rojo Cereza", "Pardo", "Blanco", "Barcino"]

        milking_cows: list[Animal] = []
        pregnant_cows: list[Animal] = []
        active_animals: list[Animal] = []
        bulls: list[Animal] = []

        for i in range(1, 33):
            tag = f"GVC-H-{i:03d}"
            if db.scalar(select(Animal).where(Animal.tag_id == tag)) is not None:
                continue
            birth = today - timedelta(days=random.randint(240, 2100))
            if i <= 18:
                lot, weight, status_val, is_active = lot_ordeno, Decimal(str(round(random.uniform(470.0, 610.0), 2))), CattleStatus.ACTIVO, True
            elif i <= 24:
                lot, weight, status_val, is_active = lot_novillas, Decimal(str(round(random.uniform(380.0, 460.0), 2))), CattleStatus.ACTIVO, True
            elif i <= 28:
                lot, weight, status_val, is_active = lot_cria, Decimal(str(round(random.uniform(140.0, 250.0), 2))), CattleStatus.ACTIVO, True
            elif i <= 30:
                lot, weight, status_val, is_active = lot_hospital, Decimal(str(round(random.uniform(440.0, 520.0), 2))), CattleStatus.ACTIVO, True
            elif i == 31:
                lot, weight, status_val, is_active = None, Decimal("530.00"), CattleStatus.VENDIDO, False
            else:
                lot, weight, status_val, is_active = None, Decimal("490.00"), CattleStatus.MUERTO, False

            animal = Animal(
                finca_id=farm.id,
                tag_id=tag,
                name=female_names[i - 1],
                gender=CattleGender.HEMBRA,
                birth_date=birth,
                breed=random.choice(dairy_breeds),
                color=random.choice(colors),
                current_weight=weight,
                status=status_val,
                lote_id=lot.id if lot else None,
                is_active=is_active,
                created_at=max(start_dt, _dt_from_date(birth, 8, 0)),
            )
            db.add(animal)
            db.flush()

            if is_active:
                active_animals.append(animal)
                if i <= 18:
                    milking_cows.append(animal)
                if 15 <= i <= 24:
                    pregnant_cows.append(animal)
                db.add(
                    LotMovement(
                        animal_id=animal.id,
                        from_lot_id=lot_novillas.id if lot == lot_ordeno else lot_cria.id,
                        to_lot_id=lot.id,
                        moved_at=one_year_ago + timedelta(days=random.randint(60, 300)),
                        notes="Rotación de pradera según etapa productiva",
                        created_by=mayordomo.id,
                    )
                )
            elif status_val == CattleStatus.VENDIDO:
                db.add(
                    AnimalExit(
                        animal_id=animal.id,
                        exit_type=ExitType.VENTA,
                        exit_date=today - timedelta(days=42),
                        price=Decimal("4850000.00"),
                        buyer="Subasta Ganadera de Medellín S.A.",
                        notes="Vaca de descarte por finalización de ciclo lechero",
                        lot_id=lot_ordeno.id,
                        created_by=dueno.id,
                    )
                )
            else:
                db.add(
                    AnimalExit(
                        animal_id=animal.id,
                        exit_type=ExitType.MUERTE,
                        exit_date=today - timedelta(days=95),
                        cause="Timpanismo agudo post-pastoreo",
                        notes="Necropsia y disposición sanitaria registrada",
                        lot_id=lot_hospital.id,
                        created_by=vet.id,
                    )
                )

        for j in range(1, 14):
            tag = f"GVC-M-{j:03d}"
            if db.scalar(select(Animal).where(Animal.tag_id == tag)) is not None:
                continue
            birth = today - timedelta(days=random.randint(280, 1800))
            if j <= 2:
                lot, weight, status_val, is_active = lot_novillas, Decimal(str(round(random.uniform(740.0, 860.0), 2))), CattleStatus.ACTIVO, True
            elif j <= 8:
                lot, weight, status_val, is_active = lot_ceba, Decimal(str(round(random.uniform(360.0, 495.0), 2))), CattleStatus.ACTIVO, True
            elif j <= 10:
                lot, weight, status_val, is_active = lot_hospital, Decimal(str(round(random.uniform(340.0, 410.0), 2))), CattleStatus.ACTIVO, True
            else:
                lot, weight, status_val, is_active = None, Decimal("515.00"), CattleStatus.VENDIDO, False

            animal = Animal(
                finca_id=farm.id,
                tag_id=tag,
                name=male_names[j - 1],
                gender=CattleGender.MACHO,
                birth_date=birth,
                breed="Holstein" if j <= 2 else random.choice(beef_breeds),
                color=random.choice(colors),
                current_weight=weight,
                status=status_val,
                lote_id=lot.id if lot else None,
                is_active=is_active,
                created_at=start_dt,
            )
            db.add(animal)
            db.flush()

            if is_active:
                active_animals.append(animal)
                if j <= 2:
                    bulls.append(animal)
            else:
                db.add(
                    AnimalExit(
                        animal_id=animal.id,
                        exit_type=ExitType.VENTA,
                        exit_date=today - timedelta(days=15 * (j - 10)),
                        price=Decimal("4320000.00"),
                        buyer="Frigorífico Carnes de Antioquia",
                        notes="Novillo cebado finalizado",
                        lot_id=lot_ceba.id,
                        created_by=dueno.id,
                    )
                )

        if milking_cows:
            prod_batch = []
            for day_offset in range(365, -1, -1):
                rec_date = today - timedelta(days=day_offset)
                for cow in milking_cows[(day_offset % 8):(day_offset % 8) + 10]:
                    liters = round(random.uniform(16.5, 28.4), 2)
                    prod_batch.append(
                        ProductionRecord(
                            animal_id=cow.id,
                            created_by=mayordomo.id,
                            record_type="LECHE",
                            quantity=Decimal(f"{liters:.3f}"),
                            unit="LITROS",
                            recorded_at=_dt_from_date(rec_date, 6, 15),
                            notes="Ordeño doble turno AM/PM",
                        )
                    )
            db.add_all(prod_batch)
            db.flush()

        for animal in active_animals:
            for v_days in (310, 130):
                db.add(
                    CattleEvent(
                        animal_id=animal.id,
                        event_type=EventType.VACUNACION,
                        event_date=today - timedelta(days=v_days),
                        weight=animal.current_weight,
                        description="Ciclo oficial Fiebre Aftosa y Carbón Sintomático",
                        withdrawal_days=0,
                        performed_by_id=vet.id,
                    )
                )
            base_w = float(animal.current_weight)
            for idx_q, q_days in enumerate((330, 240, 150, 45)):
                hist_w = round(max(80.0, base_w - (4 - idx_q) * 14.5), 2)
                db.add(
                    CattleEvent(
                        animal_id=animal.id,
                        event_type=EventType.PESAJE,
                        event_date=today - timedelta(days=q_days),
                        weight=Decimal(f"{hist_w:.2f}"),
                        description=f"Control de ganancia de peso trimestre {idx_q + 1}",
                        withdrawal_days=0,
                        performed_by_id=mayordomo.id,
                    )
                )
            db.add(
                HealthRecord(
                    animal_id=animal.id,
                    created_by=vet.id,
                    record_type="DESPARASITACION",
                    recorded_at=_dt_from_date(today - timedelta(days=75), 9, 0),
                    diagnosis="Control preventivo de parásitos",
                    treatment="Ivermectina 1% subcutánea",
                    dose="1 ml / 50 kg",
                    veterinarian="Dra. Laura Gómez",
                    next_check_at=_dt_from_date(today + timedelta(days=105), 9, 0),
                    notes="Buena condición corporal",
                )
            )

        hospital_animals = [a for a in active_animals if a.lote_id == lot_hospital.id]
        clinical_cases = [
            ("Mastitis subclínica cuarto anterior derecho", "Cefalexina intramamaria + antiinflamatorio", "1 jeringa c/12h por 3 días", 5),
            ("Pododermatitis interdigital leve", "Limpieza quirúrgica + Oxitetraciclina LA", "20 ml IM dosis única", 7),
            ("Hemoparásitos (Anaplasmosis leve)", "Dipropionato de imidocarb + complejo B", "2.5 ml / 100 kg", 14),
            ("Retención de placenta post-parto", "Lavado intrauterino + Oxitocina + antibiótico", "15 ml IM por 3 días", 6),
        ]
        for idx_h, animal in enumerate(hospital_animals):
            diag, treat, dose, w_days = clinical_cases[idx_h % len(clinical_cases)]
            rec_day = today - timedelta(days=idx_h + 1)
            db.add(
                HealthRecord(
                    animal_id=animal.id,
                    created_by=vet.id,
                    record_type="TRATAMIENTO",
                    recorded_at=_dt_from_date(rec_day, 10, 30),
                    diagnosis=diag,
                    treatment=treat,
                    dose=dose,
                    veterinarian="Dra. Laura Gómez",
                    next_check_at=_dt_from_date(today + timedelta(days=3), 10, 0),
                    notes="En observación en Corral Hospital",
                )
            )
            db.add(
                CattleEvent(
                    animal_id=animal.id,
                    event_type=EventType.TRATAMIENTO,
                    event_date=rec_day,
                    weight=animal.current_weight,
                    description=f"{diag} - {treat}",
                    withdrawal_days=w_days,
                    performed_by_id=vet.id,
                )
            )

        sire_id = bulls[0].id if bulls else None
        for idx_p, cow in enumerate(pregnant_cows):
            days_until_birth = 5 + idx_p * 4 if idx_p < 6 else 45 + idx_p * 10
            expected_birth = today + timedelta(days=days_until_birth)
            service_day = expected_birth - timedelta(days=283)
            db.add(
                BreedingRecord(
                    animal_id=cow.id,
                    related_animal_id=sire_id,
                    created_by=vet.id,
                    record_type="INSEMINACION",
                    recorded_at=_dt_from_date(service_day, 7, 0),
                    expected_at=_dt_from_date(expected_birth, 7, 0),
                    notes="Servicio confirmado con toro reproductor",
                )
            )
            db.add(
                BreedingRecord(
                    animal_id=cow.id,
                    related_animal_id=sire_id,
                    created_by=vet.id,
                    record_type="GESTACION",
                    recorded_at=_dt_from_date(service_day + timedelta(days=45), 11, 0),
                    expected_at=_dt_from_date(expected_birth, 7, 0),
                    notes="Palpación rectal positiva",
                )
            )

        for cow in milking_cows[:6]:
            db.add(
                BreedingRecord(
                    animal_id=cow.id,
                    related_animal_id=sire_id,
                    created_by=vet.id,
                    record_type="PARTO",
                    recorded_at=_dt_from_date(today - timedelta(days=random.randint(180, 310)), 5, 45),
                    notes="Parto eutócico normal",
                )
            )

        for action, ent_type, ent_id, details, a_date in [
            ("CREATE", "FARM", farm.id, "Apertura de Hacienda El Paraíso en GAVAC", one_year_ago),
            ("BULK_IMPORT", "ANIMAL", None, "Inventario inicial de 45 semovientes registrado", one_year_ago + timedelta(days=1)),
            ("VACCINATION_CYCLE", "HEALTH", None, "Cierre primer ciclo oficial de vacunación", today - timedelta(days=310)),
            ("VACCINATION_CYCLE", "HEALTH", None, "Cierre segundo ciclo oficial de vacunación", today - timedelta(days=130)),
            ("EXIT_SALE", "ANIMAL", None, "Venta de lote de novillos cebados a frigorífico", today - timedelta(days=30)),
        ]:
            db.add(
                AuditLog(
                    farm_id=farm.id,
                    actor_user_id=dueno.id,
                    action=action,
                    entity_type=ent_type,
                    entity_id=ent_id,
                    details=details,
                    created_at=_dt_from_date(a_date, 16, 0),
                )
            )

        db.commit()
        logger.info("Sembrado ganadero de 1 año completado exitosamente.")
    except Exception as exc:
        db.rollback()
        logger.exception("Error ejecutando sembrado ganadero automático: %s", exc)
    finally:
        db.close()


@asynccontextmanager
async def lifespan(_: FastAPI):
    seed_one_year_cattle_data()
    yield


app = FastAPI(title="Gestión Ganadera API", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_cors_origins,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1|10\.0\.2\.2)(:\d+)?|https://.*\.vercel\.app",
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health", tags=["Salud"])
def health(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
        return {"status": "ok", "service": "gestion-ganadera-api", "database": "connected"}
    except Exception as error:
        return Response(
            content=f'{{"status":"error","service":"gestion-ganadera-api","database":"disconnected","detail":"{error}"}}',
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            media_type="application/json",
        )


for router in (
    auth.router,
    farms.router,
    dashboard.router,
    alerts.router,
    animals.router,
    lots.router,
    exits.router,
    events.router,
    inventory.router,
    production.router,
    health_records.router,
    breeding.router,
    reports.router,
    social_auth.router,
    users.router,
):
    app.include_router(router)
    