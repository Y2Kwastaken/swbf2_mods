package install

import (
	"strconv"
	"strings"
)

// CompareVersions says which of two versions like 0.2.1 is the newer: -1, 0 or 1. A part that is missing counts as 0.
func CompareVersions(a, b string) int {
	pa, pb := strings.Split(a, "."), strings.Split(b, ".")
	for i := 0; i < len(pa) || i < len(pb); i++ {
		if na, nb := part(pa, i), part(pb, i); na < nb {
			return -1
		} else if na > nb {
			return 1
		}
	}
	return 0
}

func part(parts []string, i int) int {
	if i >= len(parts) {
		return 0
	}
	n, _ := strconv.Atoi(parts[i])
	return n
}
