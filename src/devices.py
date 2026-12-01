from pprint import pprint
from re import findall, I, M, search
from subprocess import Popen, PIPE, STDOUT
from sys import argv


def parse_int_with_separators(value):
    """Parse an integer from smartctl text, ignoring . /, and optional [hint] suffix."""
    if value is None:
        return None
    text = str(value).split(' [', 1)[0].replace('.', '').replace(',', '')
    rex = search(r'(\d+)', text)
    if rex:
        return int(rex.group(1))
    return None


class Device(object):
    def __init__(self, path, timeout=3):
        self.path = path
        self.name = path.split('/')[-1]
        self.info = {}
        self.timeout = float(timeout)

        self.smart_data = {}
        self.smart_info = {}
        self.smart_health = 'UNKNOWN'
        self.smart_support = 'UNKNOWN'
        self.vendor_model = ''

    def _run_smartctl(self, *extra_args):
        cmd = ['smartctl', *extra_args, '-a', self.path]
        process = Popen(cmd, stdout=PIPE, stderr=STDOUT)
        if self.timeout:
            process.wait(self.timeout)
        else:
            process.wait()
        return process.stdout.read().decode()

    def fetch_smart(self):
        self.smart_data = {}
        self.smart_info = {}
        self.smart_health = 'UNKNOWN'
        self.smart_support = 'UNKNOWN'
        self.vendor_model = ''

        output = self._run_smartctl()

        # Unknown USB bridges often still work with SCSI-ATA Translation (-d sat).
        if 'Unknown USB bridge' in output:
            sat_output = self._run_smartctl('-d', 'sat')
            if ('=== START OF READ SMART DATA SECTION ===' in sat_output
                    or 'SMART overall-health self-assessment test result:' in sat_output
                    or 'SMART Health Status:' in sat_output):
                output = sat_output
            else:
                self.smart_health = 'USBB'

#        if returncode != 0:  # TODO: IMPROVE ERROR HANDLING!
#            raise FileNotFoundError(self.path)
        try:
            rex_support = search(r'SMART support is:\s*(Enabled|Disabled)', output)
            if rex_support:
                self.smart_support = rex_support.group(1)

            if 'Unknown USB bridge' in output:
                self.smart_health = 'USBB'

            if self.name.startswith('nvme'):
                info_data, smart_data = output.split('=== START OF SMART DATA SECTION ===')
            elif self.name.startswith('sr') or self.smart_support == 'Disabled':
                info_data = output.split('=== START OF INFORMATION SECTION ===')[1]
                smart_data = None
            else:
                info_data, smart_data = output.split('=== START OF READ SMART DATA SECTION ===')

            rex_health = search(r'(SMART overall-health self-assessment test result:|SMART Health Status:)\s*([\w\s\-!]+?)\n', output)

            if rex_health:
                self.smart_health = rex_health.group(2).strip()


            for m in findall(r'^(.+):\s+(.*)', info_data, flags=M):
                self.smart_info[m[0]] = m[1]

            if self.name.startswith('sd') and smart_data:
                for m in findall(r'^\s*(\d+)\s*([\w-]+)\s+(\w*)\s*(\w*)\s*(\w*)\s*([\w-]+)\s*([\w-]*)\s*(\w*)\s*([\w\-!]*)\s*(\d+)', smart_data, flags=M):
                    self.smart_data[m[0]] = {
                        'attribute_name': m[1],
                        'flag': m[2],
                        'value': m[3],
                        'worst': m[4],
                        'thresh': m[5],
                        'type': m[6],
                        'updated': m[7],
                        'when_failed': m[8],
                        'raw_value': m[9]
                    }

            elif self.name.startswith('nvme'):
                for m in findall(r'^(.+):\s+(.*)', smart_data, flags=M):
                    self.smart_data[m[0]] = m[1]

            if 'Vendor' in self.smart_info:
                self.vendor_model += self.smart_info['Vendor'].lower()
            if 'Model Family' in self.smart_info:
                self.vendor_model += self.smart_info['Model Family'].lower()
            if 'Product' in self.smart_info:
                self.vendor_model += self.smart_info['Product'].lower()

        except ValueError:
            pass

    def analyse(self, mode):
        match mode:
            case 'lifetime':
                return self._lifetime()
            case 'runtime':
                return self._runtime()
            case 'rotation':
                return self._rotation()
            case 'size':
                return self._size()
            case 'health':
                return self._health()
            case 'written':
                return self._written()
            case _:
                raise AttributeError(f'Unknown mode: {mode}')

    def _lifetime_from_wear_attrs(self):
        """Remaining life % from SATA attrs whose name matches Life / Wear / Media_Wearout."""
        candidates = []
        for attr in self.smart_data.values():
            if not isinstance(attr, dict):
                continue
            name = attr.get('attribute_name', '')
            if not search(r'Life|Wear|Media_Wearout', name, flags=I):
                continue
            try:
                value = int(attr['value'])
                int(attr['thresh'])  # require a numeric threshold
            except (KeyError, TypeError, ValueError):
                continue
            if 0 <= value <= 100:
                candidates.append(value)
        return min(candidates) if candidates else None

    def _lifetime(self):
        if not self.smart_data and not self.smart_info:
            return None

        lifetime = None

        if self.name.startswith('nvme'):
            if 'Percentage Used' in self.smart_data:
                used = int(self.smart_data['Percentage Used'].split('%')[0])
                lifetime = 100 - used

        elif self.name.startswith('sd'):
            # Normalized value from Wear/Life/Media_Wearout attrs (e.g. 177 Wear_Leveling_Count).
            # Do not use Samsung 179 raw: "Used_Rsvd_Blk_*" raw 0 means unused reserves, not 0% life.
            lifetime = self._lifetime_from_wear_attrs()

        return lifetime

    def _health(self):
        health = self.smart_health
        sector_sum = 0

        if self.smart_support == 'Disabled':
            health = 'DSBLD'

        elif self.name.startswith('sd'):
            if 'SMART support is' in self.smart_info and self.smart_info['SMART support is'] == 'Disabled':
                health = 'DSBLD'

            if health == 'PASSED':
                if '199' in self.smart_data:  # UDMA_CRC_Error_Count
                    if int(self.smart_data['199']['raw_value']) >= 500:
                        health = 'UDMA'

                for i in [str(i) for i in [5, 187, 196, 197, 198] if str(i) in self.smart_data]:  # 5:Reallocated_Sector_Ct, 187:Uncorrectable_Error_Cnt, 196:Reallocated_Event_Count, 197:Current_Pending_Sector, 198:Uncorrectable_Sector_Count
                    sector_sum += int(self.smart_data[i]['raw_value'])

                #: TODO -> INCORRECT!
                if 'crucial' in self.vendor_model and '172' in self.smart_data:  # Erase_Fail_Count
                    sector_sum += int(self.smart_data['172']['raw_value'])

        elif self.name.startswith('nvme'):
            spare_low = False
            if 'Available Spare' in self.smart_data and 'Available Spare Threshold' in self.smart_data:
                try:
                    spare = int(self.smart_data['Available Spare'].split('%')[0])
                    thresh = int(self.smart_data['Available Spare Threshold'].split('%')[0])
                    spare_low = spare <= thresh
                except ValueError:
                    pass

            if 'Critical Warning' in self.smart_data and self.smart_data['Critical Warning'] != '0x00':
                health = 'WARN'
            elif spare_low:
                health = 'SPARE'
            elif 'Critical Comp. Temperature Time' in self.smart_data and self.smart_data['Critical Comp. Temperature Time'] != '0':
                health = 'TEMP E'
            elif 'Warning  Comp. Temperature Time' in self.smart_data and self.smart_data['Warning  Comp. Temperature Time'] != '0':
                health = 'TEMP W'
            elif 'Media and Data Integrity Errors' in self.smart_data:
                sector_sum += int(self.smart_data['Media and Data Integrity Errors'])

        if sector_sum > 0:
            health = str(sector_sum)

        return health

    def _size(self):
        raw_size = None

        if 'Total NVM Capacity' in self.smart_info:
            raw_size = self.smart_info['Total NVM Capacity']

        elif 'User Capacity' in self.smart_info:
            raw_size = self.smart_info['User Capacity']

        if raw_size:
            return parse_int_with_separators(raw_size)

    def _rotation(self):
        if self.name.startswith('nvme'):
            return 'NVMe'
        elif 'Rotation Rate' in self.smart_info:
            if self.smart_info['Rotation Rate'] == 'Solid State Device':
                return 'SSD'
            elif ' rpm' in self.smart_info['Rotation Rate']:
                return self.smart_info['Rotation Rate'].split(' rpm', 1)[0]
        return False

    def _runtime(self):
        hours = False

        if self.name.startswith('sd') and '9' in self.smart_data:
            hours = parse_int_with_separators(self.smart_data['9']['raw_value'])

        elif self.name.startswith('nvme') and 'Power On Hours' in self.smart_data:
            hours = parse_int_with_separators(self.smart_data['Power On Hours'])

        if hours:
            if hours < 24:
                if hours == 1:
                    hours = '{} hour'.format(hours)
                else:
                    hours = '{} hours'.format(hours)
            elif hours < 365 * 24:
                hours = '{:.1f} days'.format(hours / 24)
            else:
                hours = '{:.1f} years'.format(hours / 24 / 365)

        return hours

    def _written(self):
        if self.name.startswith('sd'):
            if '241' in self.smart_data:
                attr = self.smart_data['241']
                count = parse_int_with_separators(attr['raw_value'])
                if count is not None:
                    return {
                        'count': count,
                        'attribute_name': attr.get('attribute_name', ''),
                    }
        elif self.name.startswith('nvme'):
            if 'Data Units Written' in self.smart_data:
                count = parse_int_with_separators(self.smart_data['Data Units Written'])
                if count is not None:
                    return {'count': count, 'attribute_name': ''}


if __name__ == '__main__':
    dev = Device(argv[1])
    dev.fetch_smart()
    pprint(dev.smart_info)
    #print(dev.analyse('lifetime'))
    pprint(dev.smart_data)
    #print(dev.health.encode())
    #print(dev.support.encode())
