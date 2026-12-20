"""Offline backdrop checks. Run with python scripts/tools/test_clearance.py."""
import unittest
import numpy as np
from clearance import Clearance


class ClearanceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plan = Clearance({
            "floor": [[-3,-3],[3,-3],[3,3],[-3,3]],
            "obstacles": [[[-.5,-2.88],[.5,-2.88],[.5,-1],[-.5,-1]]],
        })

    def test_wall_gap_and_aisle(self):
        self.assertEqual(self.plan.occupied(np.array([0.,1.]), np.array([-2.94,-2.])).tolist(),
                         [False, True])

    def test_reverse_view_constrains_height(self):
        front = {"pos": [0,2.7,2]}
        reverse = {"pos": [0,2.7,-2.95]}
        surface = ((0,-1.1), (.05,.05), .7, .35)
        self.assertEqual(self.plan.headroom([front], *surface), .35)
        self.assertLess(self.plan.headroom([front,reverse], *surface), .1)

    def overlaps(self, depth, height=1):
        cam = {"pos": [0,height,2], "look": [0,height,0], "fov": 60}
        _, edge, centre = self.plan.check(cam, np.array([[4.]]), np.array([[depth]]))
        return edge.item(), centre.item()

    def test_sightline(self):
        self.assertEqual(self.overlaps(3.5), (False,False))
        self.assertEqual(self.overlaps(2.85), (True,False))
        self.assertEqual(self.overlaps(1.), (True,True))
        self.assertEqual(self.overlaps(1., 2.6), (False,False))


if __name__ == "__main__":
    unittest.main()
