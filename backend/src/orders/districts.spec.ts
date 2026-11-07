import { readFileSync } from "node:fs";
import { join } from "node:path";

type Districts = {
  DISTRICTS: readonly string[];
  normalizeDistrict: (value: string) => string;
};

const contract = JSON.parse(
  readFileSync(
    join(__dirname, "../../../specs/005-order-intake/contracts/districts.json"),
    "utf8",
  ),
) as { districts: string[]; aliases: Record<string, string> };

function load(): Districts {
  return jest.requireActual<Districts>("./districts");
}

describe("districts", () => {
  it("lists exactly the districts in the shared contract", () => {
    expect([...load().DISTRICTS]).toEqual(contract.districts);
  });

  it("maps every district name to itself", () => {
    const { DISTRICTS, normalizeDistrict } = load();
    for (const district of DISTRICTS)
      expect(normalizeDistrict(district)).toBe(district);
  });

  it("maps every alias in the shared contract", () => {
    const { normalizeDistrict } = load();
    for (const [input, expected] of Object.entries(contract.aliases)) {
      expect({ input, result: normalizeDistrict(input) }).toEqual({
        input,
        result: expected,
      });
    }
  });
});
