import os
import random
import sys
from datetime import date, datetime, timedelta, timezone

from app.core.db import Base, SessionLocal, engine
from app.core.security import hash_password
from app.models import (
    Animal, AnimalExit, BreedingRecord, CattleEvent, CattleGender, CattleStatus,
    EventType, ExitType, Farm, HealthRecord, InventoryItem, InventoryMovement,
    Lot, ProductionRecord, User, UserRole
)


def _config():
    production = os.getenv("ENVIRONMENT", "development").lower() == "production"
    admin_email = os.getenv("SEED_ADMIN_EMAIL", "admin@ganadera.com")
    admin_password = os.getenv("SEED_ADMIN_PASSWORD") or "Password123Secure!"
    worker_password = os.getenv("SEED_WORKER_PASSWORD") or "Password123Secure!"

    if production and os.getenv("ALLOW_SEED_IN_PRODUCTION") != "1":
        sys.exit("Seed bloqueado en producción. Define ALLOW_SEED_IN_PRODUCTION=1 para continuar.")

    return {
        "production": production,
        "admin_email": admin_email,
        "admin_password": admin_password,
        "worker_password": worker_password,
    }


# Listas de nombres y razas realistas para generar 100+ animales
NOMBRES_HEMBRAS = [
    "Margarita", "Lucero", "Gitana", "Paloma", "Princesa", "Mariposa", "Esmeralda",
    "Reina", "Camelia", "Perla", "Campesina", "Diana", "Estrella", "Canela", "Luna",
    "Amapola", "Flor", "Sombra", "Sinfonía", "Girasol", "Aurora", "Niebla", "Bruna",
    "Brisa", "Chispita", "Clara", "Dorada", "Esperanza", "Lluvia", "Gaviota", "Milagrosa",
    "Nube", "Orquídea", "Rosita", "Rubí", "Serena", "Triana", "Violeta", "Zafira",
    "Paloma Rosa", "Consentida", "Muñeca", "Pintada", "Sombra Clara", "Castaña",
]

NOMBRES_MACHOS = [
    "Sultán", "Tornado", "Cacique", "Barón", "Capricho", "Zafiro", "Titanio",
    "Relámpago", "Centella", "Diamante", "Furia", "Valiente", "Poderoso", "Apolo",
    "Campeón", "Rambo", "Bravío", "Trueno", "César", "Guerrero", "Monarca", "Gigante",
    "Faraón", "Hércules", "Titán", "Rayo", "Fuego", "Vikingo", "Tigre", "Condor",
]

RAZAS_LECHERAS = ["Gyr Lechero", "Holstein Pura", "Jersey", "F1 Holstein x Gyr", "Pardo Suizo"]
RAZAS_CARNE = ["Brahman Blanco", "Brahman Rojo", "Angus Negro", "Simmental", "Nelore", "Guzerá", "F1 Brahman x Angus"]
COLORES = ["Overo Negro", "Blanco Canoso", "Rojo Hosco", "Marrón Claro", "Pardo Oscuro", "Bayo", "Castaño", "Negro", "Grisaceo"]


def seed():
    Base.metadata.create_all(bind=engine)
    cfg = _config()
    db = SessionLocal()
    now_utc = datetime.now(timezone.utc)
    today = date.today()

    # Semilla fija para reproducibilidad exacta
    random.seed(42)

    try:
        print("🌱 Iniciando inserción de 100+ animales y datos enriquecidos para GAVAC...")

        # 1. Crear Usuarios con sus roles y contraseñas
        usuarios_data = [
            {"email": cfg["admin_email"], "full_name": "Administrador GAVAC", "role": UserRole.ADMIN, "password": cfg["admin_password"]},
            {"email": "dueno@ganadera.com", "full_name": "Don Fernando Restrepo (Propietario)", "role": UserRole.DUENO, "password": cfg["admin_password"]},
            {"email": "veterinario@ganadera.com", "full_name": "Dra. Sofía Martínez (Veterinaria)", "role": UserRole.VETERINARIO, "password": cfg["admin_password"]},
            {"email": "mayordomo@ganadera.com", "full_name": "Carlos Pérez (Mayordomo)", "role": UserRole.MAYORDOMO, "password": cfg["worker_password"]},
            {"email": "worker@ganadera.com", "full_name": "Trabajador de Campo", "role": UserRole.MAYORDOMO, "password": cfg["worker_password"]},
        ]

        users_map = {}
        for u in usuarios_data:
            user = db.query(User).filter(User.email == u["email"]).first()
            if not user:
                user = User(
                    email=u["email"],
                    full_name=u["full_name"],
                    hashed_password=hash_password(u["password"]),
                    role=u["role"],
                    is_active=True,
                )
                db.add(user)
                db.commit()
                db.refresh(user)
                print(f"  ✅ Usuario registrado: {user.email} ({user.role})")
            users_map[u["email"]] = user

        admin = users_map[cfg["admin_email"]]
        dueno = users_map["dueno@ganadera.com"]
        vet = users_map["veterinario@ganadera.com"]
        mayordomo = users_map["mayordomo@ganadera.com"]

        # 2. Crear Fincas Representativas
        fincas_data = [
            {"name": "Hacienda El Paraíso", "location": "Km 15 Vía Buga - Tuluá, Valle del Cauca", "owner_id": dueno.id},
            {"name": "Finca San José", "location": "Vereda La Florida, Santa Rosa de Osos, Antioquia", "owner_id": dueno.id},
            {"name": "Agropecuaria La Esperanza", "location": "Km 22 Vía Montería - Planeta Rica, Córdoba", "owner_id": dueno.id},
        ]

        farms_map = {}
        for f in fincas_data:
            farm = db.query(Farm).filter(Farm.name == f["name"]).first()
            if not farm:
                farm = Farm(
                    name=f["name"],
                    location=f["location"],
                    owner_id=f["owner_id"],
                )
                db.add(farm)
                db.commit()
                db.refresh(farm)
                print(f"  ✅ Finca creada: {farm.name} (ID: {farm.id})")
            farms_map[f["name"]] = farm

        # Asignación de fincas:
        # Admin y Dueño tienen la finca 1 activa por defecto pero pueden cambiar.
        # Veterinario y Mayordomo quedan fijos a sus fincas asignadas.
        if not admin.farm_id:
            admin.farm_id = farms_map["Hacienda El Paraíso"].id
        if not dueno.farm_id:
            dueno.farm_id = farms_map["Hacienda El Paraíso"].id
        if not vet.farm_id:
            vet.farm_id = farms_map["Hacienda El Paraíso"].id
        if not mayordomo.farm_id:
            mayordomo.farm_id = farms_map["Hacienda El Paraíso"].id
        db.commit()

        # 3. Crear Potreros / Lotes por Finca
        lotes_info = {
            "Hacienda El Paraíso": [
                {"name": "Potrero 1 - El Bosque (Brachiaria)", "description": "Pastura Brachiaria decumbens en rotación", "area": 35.0},
                {"name": "Potrero 2 - La Pradera (Estrella)", "description": "Pasto Estrella Africana con riego", "area": 28.5},
                {"name": "Potrero 3 - Banco de Proteína", "description": "Cercado con Matarratón y Leucaena", "area": 15.0},
                {"name": "Potrero 4 - Maternidad y Paridera", "description": "Lote especial cercado cerca al establo", "area": 10.0},
                {"name": "Potrero 5 - Reserva y Descanso", "description": "Lote de descanso arbolado", "area": 18.0},
            ],
            "Finca San José": [
                {"name": "Potrero Kikuyo Alto", "description": "Pasto Kikuyo de alta montaña", "area": 25.0},
                {"name": "Lote Lechería No. 1", "description": "Potrero plano adyacente a sala de ordeño", "area": 32.0},
                {"name": "Lote Terneras y Levante", "description": "Zona de pastoreo controlado para terneraje", "area": 18.0},
            ],
            "Agropecuaria La Esperanza": [
                {"name": "Lote Ceba 1 - Humidícola", "description": "Brachiaria humidicola para ceba intensiva", "area": 75.0},
                {"name": "Lote Ceba 2 - Panicum Maximum", "description": "Pasto Mombaça para machos de engorde", "area": 60.0},
                {"name": "Lote Cría y Reemplazos", "description": "Zona de vacas paridas y novillas", "area": 45.0},
            ],
        }

        lotes_map = {}
        for farm_name, lotes_list in lotes_info.items():
            farm = farms_map[farm_name]
            for l in lotes_list:
                lote = db.query(Lot).filter(Lot.farm_id == farm.id, Lot.name == l["name"]).first()
                if not lote:
                    lote = Lot(
                        farm_id=farm.id,
                        name=l["name"],
                        description=l["description"],
                        area_hectares=l["area"],
                        is_active=True,
                    )
                    db.add(lote)
                    db.commit()
                    db.refresh(lote)
                    print(f"  ✅ Potrero creado: {lote.name} en {farm_name}")
                lotes_map[(farm.id, l["name"])] = lote

        # 4. Generar 100+ Animales distribuidos en las 3 Fincas
        # Distribución:
        # Hacienda El Paraíso: 45 animales (tags PAR-001 a PAR-045)
        # Finca San José: 32 animales (tags SJ-101 a SJ-132)
        # Agropecuaria La Esperanza: 25 animales (tags ESP-201 a ESP-225)

        fincas_config = [
            ("Hacienda El Paraíso", "PAR", 45, ["Potrero 1 - El Bosque (Brachiaria)", "Potrero 2 - La Pradera (Estrella)", "Potrero 3 - Banco de Proteína", "Potrero 4 - Maternidad y Paridera"]),
            ("Finca San José", "SJ", 32, ["Potrero Kikuyo Alto", "Lote Lechería No. 1", "Lote Terneras y Levante"]),
            ("Agropecuaria La Esperanza", "ESP", 25, ["Lote Ceba 1 - Humidícola", "Lote Ceba 2 - Panicum Maximum", "Lote Cría y Reemplazos"]),
        ]

        animals_map = {}
        total_created = 0

        print("  🐄 Generando 100+ registros de ganado detallados...")

        for farm_name, prefix, count, lot_names in fincas_config:
            farm = farms_map[farm_name]
            farm_lots = [lotes_map[(farm.id, lname)] for lname in lot_names if (farm.id, lname) in lotes_map]

            for i in range(1, count + 1):
                tag_id = f"{prefix}-{i:03d}"
                is_female = (i % 3 != 0) # 66% hembras, 33% machos
                gender = CattleGender.HEMBRA if is_female else CattleGender.MACHO

                name = random.choice(NOMBRES_HEMBRAS) if is_female else random.choice(NOMBRES_MACHOS)
                name = f"{name} {i}" if i > 30 else name

                if farm_name in ["Hacienda El Paraíso", "Finca San José"]:
                    breed = random.choice(RAZAS_LECHERAS)
                else:
                    breed = random.choice(RAZAS_CARNE)

                # Estado: 90% Activos, 10% Vendidos
                status = CattleStatus.VENDIDO if (i == count or i == count - 1) else CattleStatus.ACTIVO

                birth_days = random.randint(300, 2200) # De 1 a 6 años
                birth = today - timedelta(days=birth_days)

                if is_female:
                    weight = round(random.uniform(380.0, 560.0), 1)
                else:
                    weight = round(random.uniform(450.0, 820.0), 1)

                lote_obj = random.choice(farm_lots) if farm_lots else None

                animal = db.query(Animal).filter(Animal.tag_id == tag_id).first()
                if not animal:
                    animal = Animal(
                        finca_id=farm.id,
                        tag_id=tag_id,
                        name=name,
                        gender=gender,
                        birth_date=birth,
                        breed=breed,
                        color=random.choice(COLORES),
                        current_weight=weight,
                        status=status,
                        lote_id=lote_obj.id if lote_obj else None,
                        is_active=True,
                    )
                    db.add(animal)
                    db.flush()
                    total_created += 1

                animals_map[tag_id] = animal

        db.commit()
        print(f"  ✅ TOTAL GANADO REGISTRADO: {len(animals_map)} animales ({total_created} creados en esta sesión)")

        # 5. Salidas de Ganado (Ventas)
        print("  💸 Generando registros de ventas y salidas de ganado...")
        sold_animals = [a for a in animals_map.values() if a.status == CattleStatus.VENDIDO]
        for idx, animal in enumerate(sold_animals):
            if not db.query(AnimalExit).filter(AnimalExit.animal_id == animal.id).first():
                sale_price = float(animal.current_weight) * 8500.0 # $8.500/kg
                exit_record = AnimalExit(
                    animal_id=animal.id,
                    exit_type=ExitType.VENTA,
                    exit_date=today - timedelta(days=5 * (idx + 1)),
                    price=sale_price,
                    buyer=f"Comprador Ganadero {idx + 1} - Frigorífico Regional",
                    cause="Venta de ganado para sacrificio / ceba comercial",
                    notes=f"Vendido en pie a $8.500 el kilo. Peso final registrado {animal.current_weight} kg.",
                    lot_id=animal.lote_id,
                    created_by=admin.id,
                )
                db.add(exit_record)
        db.commit()

        # 6. Registros de Producción de Leche (Ordeños diarios para vacas lecheras)
        print("  🥛 Generando 300+ registros de ordeño diario de leche...")
        milking_cows = [
            a for a in animals_map.values()
            if a.gender == CattleGender.HEMBRA and a.status == CattleStatus.ACTIVO
            and a.breed in RAZAS_LECHERAS
        ]

        count_prod = 0
        for cow in milking_cows[:25]: # Primeras 25 vacas lecheras
            has_prod = db.query(ProductionRecord).filter(ProductionRecord.animal_id == cow.id).first()
            if not has_prod:
                base_am = round(random.uniform(9.0, 14.0), 1)
                base_pm = round(random.uniform(7.0, 11.0), 1)

                for days_ago in range(14, -1, -1):
                    rec_date = now_utc - timedelta(days=days_ago)
                    # Ordeño AM
                    prod_am = ProductionRecord(
                        animal_id=cow.id,
                        created_by=mayordomo.id,
                        record_type="LECHE",
                        quantity=round(base_am + random.uniform(-1.0, 1.5), 1),
                        unit="litros",
                        recorded_at=rec_date.replace(hour=5, minute=30),
                        notes="Ordeño mañana - 5:30 AM",
                    )
                    # Ordeño PM
                    prod_pm = ProductionRecord(
                        animal_id=cow.id,
                        created_by=mayordomo.id,
                        record_type="LECHE",
                        quantity=round(base_pm + random.uniform(-0.8, 1.2), 1),
                        unit="litros",
                        recorded_at=rec_date.replace(hour=16, minute=0),
                        notes="Ordeño tarde - 4:00 PM",
                    )
                    db.add(prod_am)
                    db.add(prod_pm)
                    count_prod += 2
        db.commit()
        print(f"  ✅ Registros de producción de leche listos ({count_prod} nuevos ordenos registrados)")

        # 7. Registros Sanitarios (Medicamentos, Vacunaciones, Desparasitaciones)
        print("  💉 Generando registros sanitarios y medicamentos aplicados...")
        all_active_animals = [a for a in animals_map.values() if a.status == CattleStatus.ACTIVO]

        count_health = 0
        for idx, animal in enumerate(all_active_animals):
            has_health = db.query(HealthRecord).filter(HealthRecord.animal_id == animal.id).first()
            if not has_health:
                # Vacuna Fiebre Aftosa ciclo oficial
                hr_vac = HealthRecord(
                    animal_id=animal.id,
                    created_by=vet.id,
                    record_type="VACUNA",
                    recorded_at=now_utc - timedelta(days=random.randint(30, 90)),
                    diagnosis="Ciclo I de Vacunación Oficial Fiebre Aftosa",
                    treatment="Vacuna Bivalente Fiebre Aftosa ICA",
                    dose="2 ml Vía Subcutánea",
                    veterinarian="Dra. Sofía Martínez",
                    next_check_at=now_utc + timedelta(days=random.randint(60, 120)),
                    notes="Aplicación sin complicaciones. Registro oficial ICA.",
                )
                db.add(hr_vac)
                count_health += 1

                # Desparasitación periódica
                if idx % 2 == 0:
                    hr_des = HealthRecord(
                        animal_id=animal.id,
                        created_by=mayordomo.id,
                        record_type="DESPARASITACION",
                        recorded_at=now_utc - timedelta(days=random.randint(10, 40)),
                        diagnosis="Control parasitario intestinal y pulmonar",
                        treatment="Ivermectina 1% L.A.",
                        dose="1 ml / 50 kg peso corporal",
                        veterinarian="Carlos Pérez (Mayordomo)",
                        next_check_at=now_utc + timedelta(days=random.randint(30, 60)),
                        notes="Piel y condición corporal óptimas.",
                    )
                    db.add(hr_des)
                    count_health += 1

                # Tratamiento clínico para algunas vacas (Mastitis / Antibiótico)
                if idx % 10 == 0:
                    hr_trat = HealthRecord(
                        animal_id=animal.id,
                        created_by=vet.id,
                        record_type="TRATAMIENTO",
                        recorded_at=now_utc - timedelta(days=2),
                        diagnosis="Chequeo clínico mastitis / inflamación leve",
                        treatment="Oxitetraciclina L.A. + Antiinflamatorio Meloxicam",
                        dose="10 ml Intramuscular",
                        veterinarian="Dra. Sofía Martínez",
                        next_check_at=now_utc + timedelta(days=3),
                        notes="En observación con periodo de retiro de leche activo.",
                    )
                    db.add(hr_trat)
                    count_health += 1

        db.commit()
        print(f"  ✅ Registros sanitarios generados ({count_health} medicamentos y vacunas aplicadas)")

        # 8. Registros Reproductivos (Inseminaciones, Gestaciones y Partos próximos)
        print("  🐄 Generando eventos de reproducción, inseminaciones y partos...")
        females = [a for a in all_active_animals if a.gender == CattleGender.HEMBRA]

        count_breed = 0
        for idx, cow in enumerate(females[:30]):
            has_breed = db.query(BreedingRecord).filter(BreedingRecord.animal_id == cow.id).first()
            if not has_breed:
                if idx % 3 == 0:
                    # Próxima a parto (Próximos 15 días) -> Activa Alerta de parto en Dashboard!
                    br = BreedingRecord(
                        animal_id=cow.id,
                        created_by=vet.id,
                        record_type="INSEMINACION",
                        recorded_at=now_utc - timedelta(days=270),
                        expected_at=now_utc + timedelta(days=random.randint(5, 20)),
                        notes=f"Gestación avanzada ({cow.name}). Maternidad y observación.",
                    )
                elif idx % 3 == 1:
                    # Inseminación recient (Preñez confirmada)
                    br = BreedingRecord(
                        animal_id=cow.id,
                        created_by=vet.id,
                        record_type="INSEMINACION",
                        recorded_at=now_utc - timedelta(days=110),
                        expected_at=now_utc + timedelta(days=175),
                        notes="IA con semen de toro probante. Confirmada por palpar.",
                    )
                else:
                    # Palpación / Celos
                    br = BreedingRecord(
                        animal_id=cow.id,
                        created_by=vet.id,
                        record_type="PALPACION",
                        recorded_at=now_utc - timedelta(days=40),
                        expected_at=now_utc + timedelta(days=245),
                        notes="Palpación rutinaria, diagnóstico positivo.",
                    )
                db.add(br)
                count_breed += 1
        db.commit()
        print(f"  ✅ Registros reproductivos creados ({count_breed} inseminaciones y gestaciones registradas)")

        # 9. Insumos e Inventarios por Finca con Alertas
        print("  📦 Generando catálogo de insumos y movimientos de inventario...")
        for farm_name, farm in farms_map.items():
            items_seed = [
                {"name": "Sal Mineralizada 8% P", "category": "SUPLEMENTOS", "sku": f"SAL-8P-{farm.id}", "unit": "bultos", "min": 10.0, "qty_in": 40.0, "qty_out": 12.0},
                {"name": "Vacuna Fiebre Aftosa", "category": "BIOLOGICOS", "sku": f"VAC-AFT-{farm.id}", "unit": "dosis", "min": 30.0, "qty_in": 50.0, "qty_out": 48.0}, # Stock bajo!
                {"name": "Ivermectina 1% (500ml)", "category": "MEDICAMENTOS", "sku": f"MED-IVE-{farm.id}", "unit": "frascos", "min": 4.0, "qty_in": 12.0, "qty_out": 3.0},
                {"name": "Concentrado Lechería 18%", "category": "ALIMENTO", "sku": f"ALI-LEC-{farm.id}", "unit": "bultos", "min": 25.0, "qty_in": 50.0, "qty_out": 47.0}, # Stock bajo!
                {"name": "Jeringas Desechables 20ml", "category": "CLINICOS", "sku": f"CLIN-JER-{farm.id}", "unit": "cajas", "min": 3.0, "qty_in": 8.0, "qty_out": 2.0},
                {"name": "Oxitetraciclina L.A. 250ml", "category": "ANTIBIOTICOS", "sku": f"MED-OXI-{farm.id}", "unit": "frascos", "min": 5.0, "qty_in": 10.0, "qty_out": 4.0},
            ]

            for item_data in items_seed:
                item = db.query(InventoryItem).filter(InventoryItem.farm_id == farm.id, InventoryItem.sku == item_data["sku"]).first()
                if not item:
                    item = InventoryItem(
                        farm_id=farm.id,
                        name=item_data["name"],
                        category=item_data["category"],
                        sku=item_data["sku"],
                        unit=item_data["unit"],
                        minimum_quantity=item_data["min"],
                        is_active=True,
                    )
                    db.add(item)
                    db.commit()
                    db.refresh(item)

                    # Entrada
                    mov_in = InventoryMovement(
                        item_id=item.id,
                        movement_type="IN",
                        quantity=item_data["qty_in"],
                        recorded_at=now_utc - timedelta(days=30),
                        notes="Ingreso por orden de compra",
                        created_by=admin.id,
                    )
                    db.add(mov_in)

                    # Salida
                    if item_data["qty_out"] > 0:
                        mov_out = InventoryMovement(
                            item_id=item.id,
                            movement_type="OUT",
                            quantity=item_data["qty_out"],
                            recorded_at=now_utc - timedelta(days=3),
                            notes="Uso y consumo operativo en potrero",
                            created_by=mayordomo.id,
                        )
                        db.add(mov_out)
                    db.commit()

        # 10. Eventos de Pesaje (Evolución de peso para 100+ animales)
        print("  ⚖️ Generando historial de pesajes para curva de crecimiento...")
        count_weights = 0
        for animal in all_active_animals:
            has_events = db.query(CattleEvent).filter(CattleEvent.animal_id == animal.id).first()
            if not has_events:
                curr_w = float(animal.current_weight)
                w1 = round(curr_w * 0.88, 1)
                w2 = round(curr_w * 0.94, 1)

                ev1 = CattleEvent(
                    animal_id=animal.id,
                    event_type=EventType.PESAJE,
                    event_date=today - timedelta(days=90),
                    weight=w1,
                    description=f"Pesaje de control inicial ({w1} kg)",
                    withdrawal_days=0,
                    performed_by_id=mayordomo.id,
                )
                ev2 = CattleEvent(
                    animal_id=animal.id,
                    event_type=EventType.PESAJE,
                    event_date=today - timedelta(days=45),
                    weight=w2,
                    description=f"Pesaje de seguimiento trimestral ({w2} kg)",
                    withdrawal_days=0,
                    performed_by_id=mayordomo.id,
                )
                ev3 = CattleEvent(
                    animal_id=animal.id,
                    event_type=EventType.PESAJE,
                    event_date=today - timedelta(days=5),
                    weight=curr_w,
                    description=f"Pesaje más reciente ({curr_w} kg)",
                    withdrawal_days=0,
                    performed_by_id=mayordomo.id,
                )
                db.add_all([ev1, ev2, ev3])
                count_weights += 3
        db.commit()
        print(f"  ✅ Pesajes generados ({count_weights} mediciones de peso guardadas)")

        print("\n🎉 ¡ENRIQUECIMIENTO EXITOSO Y PERSISTIDO EN BASE DE DATOS!")
        print(f"  - 5 Usuarios (Admin, Dueño, Veterinario, Mayordomo, Trabajador)")
        print(f"  - 3 Fincas activas (Hacienda El Paraíso, Finca San José, Agropecuaria La Esperanza)")
        print(f"  - {len(lotes_map)} Potreros con hectáreas y descripciones completas")
        print(f"  - {len(animals_map)} Animales registrados con aretes, pesos y razas")
        print(f"  - {count_prod} Registros de Ordeño de Leche diario AM/PM")
        print(f"  - {count_health} Medicamentos, vacunas y controles sanitarios")
        print(f"  - {count_breed} Inseminaciones, gestaciones y partos agendados")
        print(f"  - Catálogo de insumos con stock y alertas automáticas")
        print(f"  - Registros de ventas de ganado con recibos en COP")

    except Exception as e:
        db.rollback()
        print(f"❌ Error al enriquecer datos de prueba: {e}")
        raise
    finally:
        db.close()


if __name__ == "__main__":
    seed()
