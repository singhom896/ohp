import Image from "next/image";
import emblem from "@/assets/images/emblem.jpg";
import GovTools from "./GovTools";
import { GOVERNMENT_NAME, GOVERNMENT_NAME_HI, MINISTRY_NAME, MINISTRY_NAME_HI } from "@/lib/site";

export default function GovStrip() {
  return (
    <div className="gov-strip">
      <div className="container gov-inner">
        <div className="gov-identity">
          <Image src={emblem} alt="Govt. of India" className="emblem" width={40} height={40} priority />
          <div>
            <strong>{GOVERNMENT_NAME} | {MINISTRY_NAME}</strong>
            <small>{GOVERNMENT_NAME_HI} | {MINISTRY_NAME_HI}</small>
          </div>
        </div>
        <GovTools />
      </div>
    </div>
  );
}
