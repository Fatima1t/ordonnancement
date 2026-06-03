from fjspcalcules import energie_kwh, simulate_fjsp


def main() -> None:
    jobs = [
        {"id": 0, "nom": "Job 0", "sequence": "0,1,2"},
        {"id": 1, "nom": "Job 1", "sequence": "1,0"},
        {"id": 2, "nom": "Job 2", "sequence": "2,0"},
    ]
    durees = {"0": 8.0, "1": 5.0, "2": 12.0}
    nb_machines = 3
     
    machines_eligibles = ["0,1", "1,2", "0,1,2"]

    print("Problème FJSP (durées en minutes)\n")    
    for j in jobs:
        print(f" {j['nom']}: gamme {j['sequence']}")
        print(f" Durées par type d'op : {durees}")
        print(f" Machines : {nb_machines}, éligibilités : {machines_eligibles}\n")

    for regle in ("FIFO", "LIFO", "SPT", "LPT"):
        cmax, bars = simulate_fjsp(
             jobs, durees, nb_machines, regle, machines_eligibles
        )
        print(f"--- {regle} --- C_max = {cmax:.1f} min, energie ~ {energie_kwh(cmax)} kWh")
    for b in sorted(bars, key=lambda x: (x.start, x.machine)):
        print(
            f"  [{b.start:5.1f},{b.end:5.1f}]  M{b.machine}  "
            f"Job{b.job} op#{b.op_index} (type {b.op_type})"
            )
        print()


if __name__ == "__main__":
    main()

